import { createHash, randomUUID } from 'node:crypto';

export const MAX_PDF_BYTES = 8 * 1024 * 1024;
const MAX_BACKUPS = 50;
const MAX_TOTAL = 200 * 1024 * 1024;
const LEASE_MS = 120_000; // Longer than the function and provider timeouts.
const pdfRoute = /^\/v1\/backups\/([a-f0-9]{32})(\/file)?$/;
const tutorRoute = /^\/v1\/lesson\/(tvm-questions|simplex-activities)\/([1-9][0-9]?)\/(en|sw)$/;
const sha256 = (input) => createHash('sha256').update(input).digest('hex');
const own = (record, key) => Object.hasOwn(record, key) ? record[key] : undefined;

export class ApiError extends Error {
  constructor(status, code) {
    super(code);
    this.status = status;
    this.code = code;
  }
}

function reject(status, code) { throw new ApiError(status, code); }

// Provider responses and bearer tokens are never included in logs or errors.
async function ownerFor(req, auth) {
  const owner = auth.ownerUid();
  if (!owner) reject(503, 'owner_not_configured');
  const header = req.headers.authorization;
  const token = typeof header === 'string' && header.length <= 8192
    && /^Bearer ([\w-]+\.[\w-]+\.[\w-]+)$/.exec(header)?.[1];
  if (!token) reject(401, 'sign_in_required');
  let identity;
  try { identity = await auth.verify(token); } catch { reject(401, 'session_invalid'); }
  if (identity?.uid !== owner || !['google.com', 'password'].includes(identity?.firebase?.sign_in_provider)) {
    reject(403, 'owner_only');
  }
  return sha256(identity.uid);
}

function api(auth, handle) {
  return async (req, res) => {
    res.set('Cache-Control', 'private, no-store');
    res.set('X-Content-Type-Options', 'nosniff');
    try {
      const owner = await ownerFor(req, auth);
      await handle(req, res, owner);
    } catch (error) {
      if (error instanceof ApiError) {
        res.status(error.status).json({ error: error.code });
      } else {
        // Do not serialize error.message: cloud SDKs can include signed URLs.
        console.error('StudyDesk backend operation failed');
        res.status(503).json({ error: 'try_again' });
      }
    }
  };
}

async function budget(store, owner, scope, now, maximum) {
  const minute = Math.floor(now / 60_000);
  const day = Math.floor(now / 86_400_000);
  await store.update(owner, (data) => {
    const perMinute = data.limits.minute;
    const last = data.limits[scope];
    const count = perMinute?.bucket === minute ? perMinute.count : 0;
    const used = last?.bucket === day ? last.count : 0;
    if (count >= 40 || used >= maximum) reject(429, 'rate_limit');
    data.limits.minute = { bucket: minute, count: count + 1 };
    data.limits[scope] = { bucket: day, count: used + 1 };
  });
}

function validatePdf(req) {
  const bytes = req.rawBody;
  if (!Buffer.isBuffer(bytes) || !bytes.length) reject(400, 'empty_file');
  if (bytes.length > MAX_PDF_BYTES) reject(413, 'file_too_large');
  if (req.headers['content-type']?.toLowerCase() !== 'application/pdf') reject(415, 'pdf_only');
  // A coarse format check, not a malware scan or a full document parser.
  if (!/^%PDF-(?:1\.[0-7]|2\.0)[\r\n]/.test(bytes.subarray(0, 12).toString('latin1'))
      || !/%%EOF[\x00\x09\x0a\x0c\x0d\x20]*$/.test(bytes.subarray(-1024).toString('latin1'))) {
    reject(415, 'invalid_pdf');
  }
  let name;
  try {
    const encoded = req.headers['x-studydesk-filename'];
    if (typeof encoded !== 'string' || encoded.length > 1600) reject(400, 'invalid_filename');
    name = decodeURIComponent(encoded).trim().normalize('NFC');
  } catch { reject(400, 'invalid_filename'); }
  if (name.length < 5 || name.length > 120 || !/\.pdf$/i.test(name) || /[\\/\p{Cc}\p{Cf}]/u.test(name)) {
    reject(400, 'invalid_filename');
  }
  return { bytes, name, size: bytes.length, hash: sha256(bytes) };
}

function publicReceipt(entry) {
  return { id: entry.id, name: entry.name, bytes: entry.bytes, sha256: entry.hash, state: entry.state, createdAt: entry.createdAt };
}

function contentDisposition(name) {
  const encoded = encodeURIComponent(name).replace(/['()*]/g, (ch) => `%${ch.charCodeAt(0).toString(16).toUpperCase()}`);
  return `attachment; filename="StudyDesk.pdf"; filename*=UTF-8''${encoded}`;
}

export function backupApi({ auth, store, cloud, now = Date.now }) {
  return api(auth, async (req, res, owner) => {
    const { method, path } = req;
    const stamp = now();
    if (method === 'GET' && path === '/v1/backups') {
      await budget(store, owner, 'list', stamp, 300);
      const desk = await store.read(owner);
      return res.json({ backups: Object.values(desk.backups).sort((a,b) => b.createdAt - a.createdAt).map(publicReceipt) });
    }
    const [, id, file] = pdfRoute.exec(path) || [];
    if (!id || (file ? method !== 'GET' : !['PUT', 'DELETE'].includes(method))) reject(404, 'route_not_found');
    const publicId = `studydesk-v1/${owner}/${id}.pdf`;
    if (file) {
      await budget(store, owner, 'download', stamp, 30);
      const entry = own((await store.read(owner)).backups, id);
      if (entry?.state !== 'ready') reject(404, 'backup_unavailable');
      const bytes = await cloud.download(publicId, entry.bytes);
      if (bytes.length !== entry.bytes || sha256(bytes) !== entry.hash) reject(502, 'backup_verification_failed');
      res.set('Content-Type', 'application/pdf');
      res.set('Content-Disposition', contentDisposition(entry.name));
      return res.send(bytes);
    }

    const value = method === 'PUT' ? validatePdf(req) : null;
    await budget(store, owner, 'write', stamp, 60);
    const op = randomUUID();
    const entry = await store.update(owner, (desk) => {
      const current = own(desk.backups, id);
      if (current?.leaseUntil > stamp) reject(409, 'operation_in_progress');
      if (value) {
        if (current && (current.hash !== value.hash || current.state.startsWith('delet'))) {
          reject(409, 'remove_old_backup_first');
        }
        if (current?.state === 'ready') return current;
        if (!current) {
          const rows = Object.values(desk.backups);
          if (rows.length >= MAX_BACKUPS || rows.reduce((s, item) => s + item.bytes, value.size) > MAX_TOTAL) {
            reject(409, 'backup_quota');
          }
        }
        desk.backups[id] = {
          id, bytes: value.size, name: current?.name ?? value.name, hash: value.hash,
          createdAt: current?.createdAt ?? stamp, state: 'uploading', leaseUntil: stamp + LEASE_MS, op,
        };
      } else {
        if (!current) return null; // Repeating a successful deletion is harmless.
        desk.backups[id] = { ...current, state: 'deleting', leaseUntil: stamp + LEASE_MS, op };
      }
      return desk.backups[id];
    });
    if (!entry) return res.status(204).end();
    if (entry.state === 'ready') return res.json(publicReceipt(entry));
    try {
      if (value) {
        const info = await cloud.upload(publicId, value.bytes);
        if (info?.public_id !== publicId || info.resource_type !== 'raw' || info.type !== 'authenticated'
            || info.bytes !== value.size || typeof info.asset_id !== 'string' || !info.asset_id) {
          reject(502, 'backup_verification_failed');
        }
        // Verify the bytes we can actually restore, including a recovered upload
        // after a timeout. Never mark a mismatched existing asset as backed up.
        const stored = await cloud.download(publicId, value.size);
        if (stored.length !== value.size || sha256(stored) !== value.hash) reject(502, 'backup_verification_failed');
      } else {
        await cloud.remove(publicId);
      }
    } catch (failure) {
      await store.update(owner, (desk) => {
        const row = own(desk.backups, id);
        if (row?.op === op) {
          row.state = value ? 'upload_failed' : 'delete_failed';
          // A provider timeout may still have written the asset. Keep the
          // original lease so an immediate delete or retry cannot race it.
          delete row.op;
        }
      });
      if (failure instanceof ApiError) throw failure;
      reject(502, value ? 'upload_failed' : 'delete_failed');
    }
    const ready = await store.update(owner, (desk) => {
      const row = own(desk.backups, id);
      if (row?.op !== op) reject(409, 'operation_changed');
      if (!value) { delete desk.backups[id]; return null; }
      row.state = 'ready';
      row.leaseUntil = 0;
      delete row.op;
      return publicReceipt(row);
    });
    return ready ? res.status(201).json(ready) : res.status(204).end();
  });
}

export const tutorPolicy = [
  'You are a patient StudyDesk tutor. Use only the supplied, verified exercise and its solution.',
  'Teach one question only. Explain the clue, why the formula applies and each substitution in order.',
  'For TVM show calculator keys, rate units, period count and what the result means. For Simplex retain Cj−Zj and explain row operations through RHS.',
  'In sw mode use natural Swahili with English classroom terms; en mode uses plain English.',
  'Keep the solution numbers unchanged. Do not guess sources, provide URLs, advance to the next question, or ask for personal information.',
  'Finish with one short understanding check. Output only concept, steps and check as JSON.',
].join(' ');

function lessonFor(packs, id, number, language) {
  const pack = own(packs, id);
  const item = pack?.questions.find((q) => q.number === Number(number));
  if (!item) reject(404, 'lesson_not_found');
  return {
    packId: id, number: item.number, language, source: pack.source, pages: item.pages,
    title: item.title, topic: item.topic, question: item.prompt,
    workedSteps: item.steps, verifiedAnswer: item.answer,
  };
}

function tutorResult(result) {
  const text = (part, max) => typeof part === 'string' && part.trim().length > 0
    && part.length <= max && !/(?:https?:\/\/|www\.)/i.test(part);
  if (!text(result?.concept, 600) || !text(result?.check, 500)
      || !Array.isArray(result?.steps) || result.steps.length < 1 || result.steps.length > 10
      || !result.steps.every((step) => text(step, 1100))) reject(502, 'invalid_explanation');
  return { concept: result.concept.trim(), steps: result.steps.map((step) => step.trim()), check: result.check.trim() };
}

export function tutorApi({ auth, store, packs, enabled, model, generate, now = Date.now }) {
  return api(auth, async (req, res, owner) => {
    if (!enabled()) reject(503, 'online_tutor_off');
    const [, id, number, language] = tutorRoute.exec(req.path) || [];
    if (!id || !['GET', 'POST'].includes(req.method)) reject(404, 'route_not_found');
    const context = lessonFor(packs(), id, number, language);
    const provider = { name: 'Google Gemini', model: model() };
    const digest = sha256(JSON.stringify({ provider, policy: tutorPolicy, context }));
    if (req.method === 'GET') {
      await budget(store, owner, 'preview', now(), 100);
      return res.json({ provider, digest, context });
    }
    let body;
    try {
      if (!/^application\/json(?:;|$)/i.test(req.headers['content-type'] ?? '')
          || !Buffer.isBuffer(req.rawBody) || req.rawBody.length > 512) reject(400, 'invalid_consent');
      body = JSON.parse(req.rawBody);
    } catch { reject(400, 'invalid_consent'); }
    if (!body || Object.keys(body).length !== 1 || body.digest !== digest) reject(409, 'review_preview_again');
    await budget(store, owner, 'explain', now(), 20);
    let output;
    try { output = await generate(provider.model, tutorPolicy, context); } catch { reject(502, 'online_explanation_unavailable'); }
    return res.json({ provider, generated: true, ...tutorResult(output), source: context.source, pages: context.pages, verifiedAnswer: context.verifiedAnswer });
  });
}
