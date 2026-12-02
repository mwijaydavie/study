// Cloudinary client helper for StudyDesk (account owner: noellyne.ai@gmail.com)
// Uses ONLY the public cloud name + unsigned upload preset 'Studyapp'.
// API Secret NEVER belongs in browser or APK code.

export const CLOUDINARY_CLOUD_NAME = import.meta.env.VITE_CLOUDINARY_CLOUD_NAME || 'gtxi7d4f';
export const CLOUDINARY_UPLOAD_PRESET = import.meta.env.VITE_CLOUDINARY_UPLOAD_PRESET || 'Studyapp';
export const MAX_UPLOAD_BYTES = 20 * 1024 * 1024; // 20 MiB

const IMAGE_EXTS = new Set(['png', 'jpg', 'jpeg', 'webp', 'gif']);
const ALLOWED_EXTS = new Set(['pdf', 'doc', 'docx', 'ppt', 'pptx', 'txt', 'png', 'jpg', 'jpeg', 'webp']);

export function detectFileMeta(fileName, mimeType = '') {
  const trimmed = String(fileName || 'study-file').trim();
  const ext = (trimmed.includes('.') ? trimmed.split('.').pop() : '').toLowerCase().replace(/[^a-z0-9]/g, '');
  const isImage = IMAGE_EXTS.has(ext) || /^image\//i.test(mimeType);
  const resourceType = isImage ? 'image' : 'raw';
  return {
    ext: ext || (isImage ? 'jpg' : 'pdf'),
    resourceType,
    allowed: ALLOWED_EXTS.has(ext) || isImage,
  };
}

export function sanitizeFolderSegment(value, fallback = 'general') {
  const clean = String(value || '').replace(/[^a-zA-Z0-9_-]/g, '').slice(0, 40);
  return clean || fallback;
}

export function generateDocId() {
  if (typeof crypto !== 'undefined' && crypto.randomUUID) {
    return crypto.randomUUID().replace(/-/g, '');
  }
  return Array.from({ length: 32 }, () => Math.floor(Math.random() * 16).toString(16)).join('');
}

/**
 * Direct unsigned upload to Cloudinary using preset 'Studyapp'.
 * Places files cleanly under studydesk/{uid}/{course}/ so ownership is strictly scoped.
 */
export async function uploadToCloudinary(file, { uid, course = 'general' }) {
  if (!uid) throw new Error('Sign in first to upload files to your StudyDesk cloud vault.');
  if (!file || !file.size) throw new Error('Choose a non-empty file to upload.');
  if (file.size > MAX_UPLOAD_BYTES) throw new Error('File exceeds the 20 MiB upload limit.');

  const { ext, resourceType, allowed } = detectFileMeta(file.name, file.type);
  if (!allowed) {
    throw new Error('Supported formats: PDF, Word (DOC/DOCX), PowerPoint (PPT/PPTX), TXT, and photos (PNG/JPG/WEBP).');
  }

  const safeCourse = sanitizeFolderSegment(course, 'general');
  const folder = `studydesk/${uid}/${safeCourse}`;
  const endpoint = `https://api.cloudinary.com/v1_1/${encodeURIComponent(CLOUDINARY_CLOUD_NAME)}/${resourceType}/upload`;

  const form = new FormData();
  form.append('file', file);
  form.append('upload_preset', CLOUDINARY_UPLOAD_PRESET);
  form.append('folder', folder);
  form.append('context', `course=${safeCourse}|app=studydesk`);

  const response = await fetch(endpoint, { method: 'POST', body: form });
  const payload = await response.json().catch(() => ({}));
  if (!response.ok || !payload.secure_url || !payload.public_id) {
    const reason = payload?.error?.message || 'Cloudinary upload failed. Check your connection and try again.';
    throw new Error(reason);
  }

  const thumbnailUrl = resourceType === 'image'
    ? payload.secure_url.replace('/upload/', '/upload/c_fill,w_480,h_320,q_auto,f_auto/')
    : '';

  return {
    id: generateDocId(),
    name: file.name.slice(0, 180),
    course: safeCourse,
    format: String(payload.format || ext).toLowerCase().slice(0, 16),
    mime: file.type || (resourceType === 'image' ? `image/${ext}` : 'application/octet-stream'),
    bytes: Number(payload.bytes || file.size),
    resourceType: payload.resource_type || resourceType,
    cloudinaryPublicId: String(payload.public_id),
    cloudinaryUrl: String(payload.secure_url),
    thumbnailUrl,
    createdAt: Date.now(),
    updatedAt: Date.now(),
  };
}
