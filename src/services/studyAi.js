// EC2 n8n StudyDesk AI & Cloudinary Ops client
// Endpoint: https://mwijay.duckdns.org/webhook/studydesk-hub (Workflow KjKYN9t4DmsBP933)

export const N8N_STUDYDESK_WEBHOOK =
  import.meta.env.VITE_N8N_STUDYDESK_WEBHOOK || 'https://mwijay.duckdns.org/webhook/studydesk-hub';

async function callHub(body, { idToken = '', timeoutMs = 35000 } = {}) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);
  try {
    const headers = { 'Content-Type': 'application/json' };
    if (idToken) headers.Authorization = `Bearer ${idToken}`;
    const res = await fetch(N8N_STUDYDESK_WEBHOOK, {
      method: 'POST',
      headers,
      body: JSON.stringify(body),
      signal: controller.signal,
    });
    const data = await res.json().catch(() => ({}));
    if (!res.ok) {
      throw new Error(data.reply || data.message || 'StudyDesk AI hub returned an error.');
    }
    return data;
  } catch (err) {
    if (err?.name === 'AbortError') {
      throw new Error('AI request timed out. Try a shorter prompt or check your internet connection.');
    }
    throw err;
  } finally {
    clearTimeout(timer);
  }
}

export function checkHubHealth() {
  return callHub({ mode: 'health' }, { timeoutMs: 10000 });
}

export function askStudyTutor({ message, course = '', context = '', history = [], language = 'sw', idToken = '' }) {
  return callHub({
    mode: 'tutor',
    language,
    course,
    message,
    context,
    history,
  }, { idToken, timeoutMs: 32000 });
}

export function explainWorkedLesson({ packId, item, source, language = 'sw', idToken = '' }) {
  return callHub({
    mode: 'tutor',
    language,
    lesson: {
      packId,
      number: item.number,
      title: item.title,
      topic: item.topic,
      source,
      pages: item.pages,
      question: item.prompt,
      workedSteps: item.steps,
      verifiedAnswer: item.answer,
    },
  }, { idToken, timeoutMs: 35000 });
}

export function analyzeStudyMaterial({
  cloudinaryUrl = '',
  format = '',
  fileName = 'Study document',
  course = 'UAUT BIT Year 2',
  language = 'sw',
  extractedText = '',
  idToken = '',
}) {
  return callHub({
    mode: 'analyze',
    cloudinaryUrl,
    format,
    fileName,
    course,
    language,
    extractedText,
  }, { idToken, timeoutMs: 45000 });
}

export function deleteCloudinaryAsset({ idToken, publicId, resourceType = 'raw' }) {
  return callHub({
    mode: 'cloudinary_delete',
    publicId,
    resourceType,
  }, { idToken, timeoutMs: 20000 });
}
