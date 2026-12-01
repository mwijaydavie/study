import { readFileSync } from 'node:fs';
import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { defineBoolean, defineSecret, defineString } from 'firebase-functions/params';
import { onRequest } from 'firebase-functions/v2/https';
import { backupApi, tutorApi } from './service.mjs';
import { cloudinaryFiles, firestoreStore, geminiTutor } from './providers.mjs';

initializeApp();
const ownerUid = defineString('STUDYDESK_OWNER_UID', { default: '' });
const cloudName = defineString('STUDYDESK_CLOUD_NAME', { default: '' });
const cloudKey = defineString('STUDYDESK_CLOUD_KEY', { default: '' });
const cloudSecret = defineSecret('STUDYDESK_CLOUD_SECRET');
const tutorEnabled = defineBoolean('STUDYDESK_TUTOR_ENABLED', { default: false });
const geminiModel = defineString('STUDYDESK_GEMINI_MODEL', { default: 'gemini-2.5-flash' });
const geminiKey = defineSecret('STUDYDESK_GEMINI_KEY');
const auth = {
  ownerUid: () => ownerUid.value(),
  verify: (token) => getAuth().verifyIdToken(token, true),
};
const store = firestoreStore(getFirestore());
const options = {
  region: 'europe-west1',
  invoker: 'public', // Native users authenticate in the handler with a Firebase ID token.
  cors: false,
  minInstances: 0,
  maxInstances: 2,
  concurrency: 4,
  timeoutSeconds: 60,
  memory: '256MiB',
};

export const studyDeskFiles = onRequest({ ...options, secrets: [cloudSecret] }, backupApi({
  auth, store,
  cloud: cloudinaryFiles(() => ({ cloud_name: cloudName.value(), api_key: cloudKey.value(), api_secret: cloudSecret.value() })),
}));

let bundled;
export const studyDeskTutor = onRequest({ ...options, secrets: [geminiKey] }, tutorApi({
  auth, store,
  packs: () => bundled ??= JSON.parse(readFileSync(new URL('./content/worked-practice.json', import.meta.url), 'utf8')),
  enabled: () => tutorEnabled.value(),
  model: () => geminiModel.value(),
  generate: geminiTutor(() => geminiKey.value()),
}));
