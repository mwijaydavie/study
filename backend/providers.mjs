import cloudinaryPackage from 'cloudinary';

const { v2: cloudinary } = cloudinaryPackage;
const mediaHosts = new Set(['api.cloudinary.com', 'res.cloudinary.com']);

export function firestoreStore(db) {
  const reference = (owner) => db.collection('studyDeskOwners').doc(owner);
  const defaults = () => ({ backups: {}, limits: {} });
  return {
    async read(owner) { return (await reference(owner).get()).data() ?? defaults(); },
    async update(owner, mutate) {
      return db.runTransaction(async (transaction) => {
        const ref = reference(owner);
        const record = (await transaction.get(ref)).data() ?? defaults();
        const value = mutate(record);
        transaction.set(ref, record);
        return value;
      });
    },
  };
}

export function cloudinaryFiles(credentials, fetcher = fetch) {
  const client = () => {
    const { cloud_name, api_key, api_secret } = credentials();
    if (!/^[\w-]+$/.test(cloud_name ?? '') || !/^\d+$/.test(api_key ?? '') || !api_secret) {
      throw new Error('Cloudinary not configured');
    }
    cloudinary.config({ cloud_name, api_key, api_secret, secure: true });
    return cloudinary;
  };
  const asset = { resource_type: 'raw', type: 'authenticated' };
  return {
    async upload(id, bytes) {
      const api = client();
      const result = await new Promise((resolve, reject) => {
        const stream = api.uploader.upload_stream({
          ...asset,
          public_id: id,
          overwrite: false,
          timeout: 18_000,
        }, (error, value) => error ? reject(error) : resolve(value));
        stream.on('error', reject);
        stream.end(bytes);
      });
      // If an earlier upload made it to storage but did not record its result,
      // overwrite:false keeps it intact. Use the same provider-scoped ID only.
      return result?.existing && (!result.asset_id || result.bytes === undefined)
        ? api.api.resource(id, { ...asset, timeout: 10_000 }) : result;
    },
    async download(id, expectedBytes) {
      const api = client();
      const signal = AbortSignal.timeout(15_000);
      let url = new URL(api.utils.private_download_url(id, '', {
        ...asset,
        attachment: true,
        expires_at: Math.floor(Date.now() / 1000) + 60,
      }));
      for (let hop = 0; hop < 3; hop++) {
        if (url.protocol !== 'https:' || !mediaHosts.has(url.hostname) || url.username || url.password || url.port) {
          throw new Error('Unexpected cloud download host');
        }
        const response = await fetcher(url, { signal, redirect: 'manual' });
        if (response.status >= 300 && response.status < 400 && response.headers.has('location')) {
          await response.body?.cancel();
          url = new URL(response.headers.get('location'), url);
          continue;
        }
        if (!response.ok || !response.body || Number(response.headers.get('content-length')) > expectedBytes) {
          await response.body?.cancel();
          throw new Error('Cloud download unavailable');
        }
        // Read at most the verified PDF length; the HTTP handler also checks SHA-256.
        const parts = [];
        let size = 0;
        for await (const chunk of response.body) {
          size += chunk.byteLength;
          if (size > expectedBytes) throw new Error('Unexpected asset length');
          parts.push(Buffer.from(chunk));
        }
        return Buffer.concat(parts, size);
      }
      throw new Error('Too many cloud redirects');
    },
    async remove(id) {
      const result = await client().uploader.destroy(id, { ...asset, invalidate: true, timeout: 18_000 });
      if (!['ok', 'not found'].includes(result?.result)) throw new Error('Cloud delete not confirmed');
    },
  };
}

export function geminiTutor(key, fetcher = fetch) {
  return async (model, policy, lesson) => {
    if (!/^gemini-[a-z0-9.-]+$/.test(model) || !key()) throw new Error('Tutor not configured');
    const response = await fetcher(`https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`, {
      method: 'POST',
      headers: { 'content-type': 'application/json', 'x-goog-api-key': key() },
      signal: AbortSignal.timeout(22_000),
      redirect: 'error',
      body: JSON.stringify({
        systemInstruction: { parts: [{ text: policy }] },
        contents: [{ role: 'user', parts: [{ text: JSON.stringify(lesson) }] }],
        generationConfig: {
          temperature: 0.2,
          maxOutputTokens: 2048,
          responseMimeType: 'application/json',
          responseSchema: {
            type: 'OBJECT',
            properties: {
              concept: { type: 'STRING' },
              steps: { type: 'ARRAY', items: { type: 'STRING' } },
              check: { type: 'STRING' },
            },
            required: ['concept', 'steps', 'check'],
          },
        },
      }),
    });
    if (!response.ok) throw new Error('Tutor unavailable');
    const result = (await response.json()).candidates?.[0];
    if (result?.finishReason !== 'STOP') throw new Error('Incomplete explanation');
    return JSON.parse(result.content.parts.filter((part) => !part.thought).map((part) => part.text).join(''));
  };
}
