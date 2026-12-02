import { initializeApp, getApps } from 'firebase/app';
import {
  getAuth,
  GoogleAuthProvider,
  onAuthStateChanged,
  signInWithPopup,
  signInWithEmailAndPassword,
  createUserWithEmailAndPassword,
  updateProfile,
  signOut,
} from 'firebase/auth';
import {
  getFirestore,
  collection,
  doc,
  setDoc,
  deleteDoc,
  onSnapshot,
  query,
  orderBy,
  limit,
} from 'firebase/firestore';

export const FIREBASE_CONFIG = {
  apiKey: import.meta.env.VITE_FIREBASE_API_KEY || 'AIzaSyCMWPvGKqpk9HBhBkLwYJ1VaKm7NGhUcso',
  authDomain: import.meta.env.VITE_FIREBASE_AUTH_DOMAIN || 'studydesk-uaut.firebaseapp.com',
  projectId: import.meta.env.VITE_FIREBASE_PROJECT_ID || 'studydesk-uaut',
  storageBucket: import.meta.env.VITE_FIREBASE_STORAGE_BUCKET || 'studydesk-uaut.firebasestorage.app',
  messagingSenderId: import.meta.env.VITE_FIREBASE_MESSAGING_SENDER_ID || '791108995083',
  appId: import.meta.env.VITE_FIREBASE_APP_ID || '1:791108995083:web:a8bfc50ffaa9070ee51f0e',
};

const app = getApps().length ? getApps()[0] : initializeApp(FIREBASE_CONFIG);
export const auth = getAuth(app);
export const db = getFirestore(app);

const googleProvider = new GoogleAuthProvider();

export function watchAuth(callback) {
  return onAuthStateChanged(auth, callback);
}

export async function signInWithGoogle() {
  const result = await signInWithPopup(auth, googleProvider);
  await upsertUserProfile(result.user);
  return result.user;
}

export async function signInWithEmail(email, password) {
  const result = await signInWithEmailAndPassword(auth, email.trim(), password);
  await upsertUserProfile(result.user);
  return result.user;
}

export async function registerWithEmail(email, password, displayName = 'Mwijay Davie') {
  const result = await createUserWithEmailAndPassword(auth, email.trim(), password);
  if (displayName.trim()) {
    await updateProfile(result.user, { displayName: displayName.trim().slice(0, 80) });
  }
  await upsertUserProfile(result.user, displayName.trim());
  return result.user;
}

export async function signOutUser() {
  await signOut(auth);
}

export async function getFreshIdToken() {
  const user = auth.currentUser;
  if (!user) return '';
  return user.getIdToken();
}

export async function upsertUserProfile(user, preferredName = '') {
  if (!user?.uid) return;
  const payload = {
    displayName: (preferredName || user.displayName || 'Mwijay Davie').slice(0, 80),
    cohort: 'UAUT BIT Year 2',
    preferredLanguage: 'sw',
    updatedAt: Date.now(),
  };
  if (user.email) payload.email = user.email.slice(0, 160);
  await setDoc(doc(db, 'users', user.uid), payload, { merge: true });
}

// -------------------------------------------------------------
// Cloud Documents (Cloudinary receipts + AI analysis kits)
// -------------------------------------------------------------
export function subscribeCloudDocuments(uid, onData, onError) {
  const q = query(collection(db, 'users', uid, 'documents'), orderBy('createdAt', 'desc'), limit(100));
  return onSnapshot(q, (snap) => {
    onData(snap.docs.map((d) => ({ ...d.data(), id: d.id })));
  }, onError);
}

export async function saveCloudDocument(uid, entry) {
  const now = Date.now();
  const payload = {
    id: entry.id,
    name: String(entry.name || 'Study document').slice(0, 180),
    course: String(entry.course || 'general').slice(0, 40),
    format: String(entry.format || 'pdf').toLowerCase().slice(0, 16),
    bytes: Number(entry.bytes || 0),
    resourceType: ['raw', 'image', 'video'].includes(entry.resourceType) ? entry.resourceType : 'raw',
    cloudinaryPublicId: String(entry.cloudinaryPublicId || '').slice(0, 300),
    cloudinaryUrl: String(entry.cloudinaryUrl || '').slice(0, 600),
    createdAt: Number(entry.createdAt || now),
    updatedAt: now,
  };
  if (entry.mime) payload.mime = String(entry.mime).slice(0, 120);
  if (entry.thumbnailUrl) payload.thumbnailUrl = String(entry.thumbnailUrl).slice(0, 600);
  if (entry.localVaultId) payload.localVaultId = String(entry.localVaultId).slice(0, 64);
  if (entry.aiSummary) payload.aiSummary = String(entry.aiSummary).slice(0, 6000);
  if (Array.isArray(entry.aiKeyPoints)) payload.aiKeyPoints = entry.aiKeyPoints.slice(0, 20);
  if (Array.isArray(entry.aiQuiz)) payload.aiQuiz = entry.aiQuiz.slice(0, 15);
  if (entry.aiAnalyzedAt) payload.aiAnalyzedAt = Number(entry.aiAnalyzedAt);
  await setDoc(doc(db, 'users', uid, 'documents', payload.id), payload, { merge: true });
  return payload;
}

export async function removeCloudDocument(uid, docId) {
  await deleteDoc(doc(db, 'users', uid, 'documents', docId));
}

// -------------------------------------------------------------
// Synced Class Notes (Web <-> Flutter APK)
// -------------------------------------------------------------
export function subscribeCloudNotes(uid, onData, onError) {
  const q = query(collection(db, 'users', uid, 'notes'), orderBy('updatedAt', 'desc'), limit(150));
  return onSnapshot(q, (snap) => {
    onData(snap.docs.map((d) => ({ ...d.data(), id: d.id })));
  }, onError);
}

export async function saveCloudNote(uid, note) {
  const now = Date.now();
  const payload = {
    id: note.id,
    course: String(note.course || 'general').slice(0, 40),
    title: String(note.title || '').slice(0, 160),
    body: String(note.body || '').slice(0, 20000),
    pinned: Boolean(note.pinned),
    createdAt: Number(note.createdAt || now),
    updatedAt: now,
  };
  await setDoc(doc(db, 'users', uid, 'notes', payload.id), payload, { merge: true });
  return payload;
}

export async function removeCloudNote(uid, noteId) {
  await deleteDoc(doc(db, 'users', uid, 'notes', noteId));
}

// -------------------------------------------------------------
// Synced Weekly Study Plan Checklist (EAT weekKey)
// -------------------------------------------------------------
export function subscribeWeekProgress(uid, weekKey, onData, onError) {
  return onSnapshot(doc(db, 'users', uid, 'progress', weekKey), (snap) => {
    if (!snap.exists()) {
      onData(null);
      return;
    }
    const data = snap.data();
    onData({ week: data.weekKey || weekKey, done: Array.isArray(data.doneIds) ? data.doneIds : [], updatedAt: data.updatedAt || 0 });
  }, onError);
}

export async function saveWeekProgress(uid, weekKey, doneIds) {
  const cleanIds = [...new Set(doneIds.filter((x) => typeof x === 'string'))].slice(0, 50);
  await setDoc(doc(db, 'users', uid, 'progress', weekKey), {
    weekKey,
    doneIds: cleanIds,
    updatedAt: Date.now(),
  }, { merge: true });
}

// -------------------------------------------------------------
// Saved AI Study Tutor History
// -------------------------------------------------------------
export function subscribeAiChats(uid, onData, onError) {
  const q = query(collection(db, 'users', uid, 'aiChats'), orderBy('createdAt', 'desc'), limit(30));
  return onSnapshot(q, (snap) => {
    onData(snap.docs.map((d) => ({ ...d.data(), id: d.id })));
  }, onError);
}

export async function saveAiChat(uid, entry) {
  const payload = {
    id: entry.id,
    mode: entry.mode === 'analyze' ? 'analyze' : 'tutor',
    course: String(entry.course || 'general').slice(0, 40),
    prompt: String(entry.prompt || '').slice(0, 2500),
    reply: String(entry.reply || '').slice(0, 12000),
    model: String(entry.model || 'n8n-ec2').slice(0, 80),
    createdAt: Number(entry.createdAt || Date.now()),
  };
  await setDoc(doc(db, 'users', uid, 'aiChats', payload.id), payload);
  return payload;
}
