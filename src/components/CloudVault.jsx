import { useEffect, useRef, useState } from 'react';
import { Cloud, ExternalLink, FileText, Image as ImageIcon, Loader2, Sparkles, Trash2, Upload } from 'lucide-react';
import {
  subscribeCloudDocuments,
  saveCloudDocument,
  removeCloudDocument,
} from '../services/firebase.js';
import { uploadToCloudinary } from '../services/cloudinary.js';
import { analyzeStudyMaterial, deleteCloudinaryAsset } from '../services/studyAi.js';
import AiKitModal from './AiKitModal.jsx';

const COURSES = [
  { id: 'FN200', label: 'FN200 · Finance' },
  { id: 'ST119', label: 'ST119 · Operations Research' },
  { id: 'IS274', label: 'IS274 · OOAD' },
  { id: 'IS264', label: 'IS264 · Databases' },
  { id: 'networking', label: 'Networking' },
  { id: 'CS243', label: 'CS243 · Computer Admin' },
  { id: 'IS237', label: 'IS237 · Algorithms' },
  { id: 'general', label: 'General / Handouts' },
];

function formatBytes(bytes) {
  if (bytes >= 1024 * 1024) return `${(bytes / (1024 * 1024)).toFixed(1)} MiB`;
  if (bytes >= 1024) return `${(bytes / 1024).toFixed(0)} KiB`;
  return `${bytes || 0} B`;
}

export default function CloudVault({ authState, selectedCourse = '', onOpenAuth }) {
  const { user, getIdToken } = authState;
  const [docs, setDocs] = useState([]);
  const [course, setCourse] = useState(selectedCourse || 'FN200');
  const [language, setLanguage] = useState('sw');
  const [uploading, setUploading] = useState(false);
  const [analyzingId, setAnalyzingId] = useState('');
  const [deletingId, setDeletingId] = useState('');
  const [status, setStatus] = useState('');
  const [error, setError] = useState('');
  const [viewingKit, setViewingKit] = useState(null);
  const fileRef = useRef(null);

  useEffect(() => {
    if (selectedCourse && COURSES.some((c) => c.id === selectedCourse)) {
      setCourse(selectedCourse);
    }
  }, [selectedCourse]);

  useEffect(() => {
    if (!user?.uid) {
      setDocs([]);
      return undefined;
    }
    return subscribeCloudDocuments(
      user.uid,
      (items) => setDocs(items),
      () => setError('Could not load synced cloud files. Check your connection.'),
    );
  }, [user?.uid]);

  async function handleFileChange(event) {
    const file = event.target.files?.[0];
    event.target.value = '';
    if (!file || !user?.uid) return;
    setUploading(true);
    setError('');
    setStatus(`Uploading ${file.name} to Cloudinary…`);
    try {
      const uploaded = await uploadToCloudinary(file, { uid: user.uid, course });
      await saveCloudDocument(user.uid, uploaded);
      setStatus(`Uploaded ${uploaded.name} and synced to your StudyDesk cloud vault.`);
    } catch (err) {
      setError(err?.message || 'Upload failed.');
      setStatus('');
    } finally {
      setUploading(false);
    }
  }

  async function handleAnalyze(item) {
    if (!user?.uid) return;
    setAnalyzingId(item.id);
    setError('');
    setStatus(`Analyzing ${item.name} with StudyDesk AI (Gemini 2.5 Flash via EC2 n8n)…`);
    try {
      const idToken = await getIdToken();
      const res = await analyzeStudyMaterial({
        cloudinaryUrl: item.cloudinaryUrl,
        format: item.format,
        fileName: item.name,
        course: item.course,
        language,
        idToken,
      });
      if (!res?.success) {
        throw new Error(res?.reply || 'Could not analyze this file.');
      }
      const updated = {
        ...item,
        aiSummary: res.summary,
        aiKeyPoints: res.keyPoints,
        aiQuiz: res.quiz,
        aiAnalyzedAt: Date.now(),
      };
      await saveCloudDocument(user.uid, updated);
      setViewingKit({
        title: item.name,
        subtitle: `${item.course} · ${res.model} via EC2 n8n`,
        kit: { summary: res.summary, keyPoints: res.keyPoints, quiz: res.quiz },
      });
      setStatus(`AI Study Kit ready for ${item.name} (synced to APK & Web).`);
    } catch (err) {
      setError(err?.message || 'AI analysis failed.');
      setStatus('');
    } finally {
      setAnalyzingId('');
    }
  }

  async function handleDelete(item) {
    if (!user?.uid) return;
    if (!window.confirm(`Remove "${item.name}" from your StudyDesk cloud vault?`)) return;
    setDeletingId(item.id);
    setError('');
    try {
      const idToken = await getIdToken();
      await removeCloudDocument(user.uid, item.id);
      if (idToken && item.cloudinaryPublicId) {
        await deleteCloudinaryAsset({
          idToken,
          publicId: item.cloudinaryPublicId,
          resourceType: item.resourceType || 'raw',
        }).catch(() => {});
      }
      setStatus(`Removed ${item.name} from cloud vault.`);
    } catch (err) {
      setError(err?.message || 'Could not remove file.');
    } finally {
      setDeletingId('');
    }
  }

  const visibleDocs = selectedCourse
    ? docs.filter((d) => d.course.toLowerCase() === selectedCourse.toLowerCase())
    : docs;

  return (
    <section className="vault-panel" aria-labelledby="vault-heading">
      <div className="vault-header">
        <div>
          <p className="eyebrow"><Cloud size={15} aria-hidden="true" /> CLOUDINARY VAULT · SYNCED WITH APK</p>
          <h2 id="vault-heading">My cloud study files</h2>
          <p>Upload PDFs, slides, DOCX, or whiteboard photos to Cloudinary (`Studyapp`) and generate instant AI summaries & quizzes.</p>
        </div>
        {!user && (
          <button className="button primary" type="button" onClick={onOpenAuth}>
            <Cloud size={16} aria-hidden="true" /> Sign in to sync files
          </button>
        )}
      </div>

      {user && (
        <>
          <div className="vault-upload-bar">
            <select
              aria-label="Course for upload"
              className="sd-select"
              value={course}
              onChange={(e) => setCourse(e.target.value)}
            >
              {COURSES.map((c) => <option key={c.id} value={c.id}>{c.label}</option>)}
            </select>

            <select
              aria-label="AI analysis language"
              className="sd-select"
              value={language}
              onChange={(e) => setLanguage(e.target.value)}
            >
              <option value="sw">AI Language: Swanglish</option>
              <option value="en">AI Language: English</option>
            </select>

            <input
              ref={fileRef}
              type="file"
              hidden
              accept=".pdf,.doc,.docx,.ppt,.pptx,.txt,.png,.jpg,.jpeg,.webp"
              onChange={handleFileChange}
            />
            <button
              className="sd-btn-sm primary"
              type="button"
              disabled={uploading}
              onClick={() => fileRef.current?.click()}
            >
              {uploading ? <Loader2 size={15} aria-hidden="true" /> : <Upload size={15} aria-hidden="true" />}
              <span>{uploading ? 'Uploading…' : 'Upload PDF / Slide / Photo'}</span>
            </button>
          </div>

          {status && <p className="sd-status-line" role="status">{status}</p>}
          {error && <p className="sd-alert" role="alert">{error}</p>}

          {visibleDocs.length === 0 ? (
            <p className="empty-folder">
              No cloud files uploaded {selectedCourse ? `for ${selectedCourse}` : 'yet'}. Files you upload here or from your Android APK appear automatically.
            </p>
          ) : (
            <div className="vault-grid">
              {visibleDocs.map((item) => {
                const canScan = ['pdf', 'png', 'jpg', 'jpeg', 'webp'].includes(String(item.format || '').toLowerCase());
                const hasKit = Boolean(item.aiSummary);
                return (
                  <article className="vault-card" key={item.id}>
                    <div className="vault-card-top">
                      {item.thumbnailUrl ? (
                        <img className="vault-thumb" src={item.thumbnailUrl} alt={item.name} loading="lazy" />
                      ) : (
                        <span className="square-icon tone-blue">
                          {item.resourceType === 'image' ? <ImageIcon size={18} /> : <FileText size={18} />}
                        </span>
                      )}
                      <div>
                        <strong>{item.name}</strong>
                        <div className="vault-meta">
                          <span className="vault-badge">{item.course}</span>
                          <span>{String(item.format || 'file').toUpperCase()}</span>
                          <span>{formatBytes(item.bytes)}</span>
                        </div>
                      </div>
                    </div>

                    <div className="vault-actions">
                      <a className="sd-btn-sm" href={item.cloudinaryUrl} target="_blank" rel="noopener noreferrer">
                        <ExternalLink size={14} aria-hidden="true" /> Open
                      </a>
                      {hasKit && (
                        <button
                          type="button"
                          className="sd-btn-sm primary"
                          onClick={() => setViewingKit({
                            title: item.name,
                            subtitle: `${item.course} · Saved AI Study Kit`,
                            kit: { summary: item.aiSummary, keyPoints: item.aiKeyPoints || [], quiz: item.aiQuiz || [] },
                          })}
                        >
                          <Sparkles size={14} aria-hidden="true" /> Study Kit
                        </button>
                      )}
                      {canScan && (
                        <button
                          type="button"
                          className="sd-btn-sm"
                          disabled={analyzingId === item.id}
                          onClick={() => handleAnalyze(item)}
                        >
                          {analyzingId === item.id ? <Loader2 size={14} /> : <Sparkles size={14} />}
                          <span>{analyzingId === item.id ? 'Scanning…' : hasKit ? 'Re-scan AI' : 'AI Summary & Quiz'}</span>
                        </button>
                      )}
                      <button
                        type="button"
                        className="sd-btn-sm"
                        disabled={deletingId === item.id}
                        onClick={() => handleDelete(item)}
                      >
                        <Trash2 size={14} aria-hidden="true" /> Remove
                      </button>
                    </div>
                  </article>
                );
              })}
            </div>
          )}
        </>
      )}

      {viewingKit && (
        <AiKitModal
          title={viewingKit.title}
          subtitle={viewingKit.subtitle}
          kit={viewingKit.kit}
          onClose={() => setViewingKit(null)}
        />
      )}
    </section>
  );
}
