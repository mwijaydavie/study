import { useEffect, useRef, useState } from 'react';
import { BookOpen, Check, Cloud, Copy, FileSearch, Loader2, NotebookPen, Pin, Plus, RotateCcw, Send, Sparkles, Trash2 } from 'lucide-react';
import {
  subscribeCloudNotes,
  saveCloudNote,
  removeCloudNote,
  subscribeAiChats,
  saveAiChat,
} from '../services/firebase.js';
import { generateDocId } from '../services/cloudinary.js';
import { askStudyTutor, analyzeStudyMaterial } from '../services/studyAi.js';
import { StudyKitViewer } from './AiKitModal.jsx';

const COURSE_OPTIONS = [
  { id: '', label: 'All BIT Year 2' },
  { id: 'FN200', label: 'FN200 · Finance' },
  { id: 'ST119', label: 'ST119 · Simplex (OR)' },
  { id: 'IS274', label: 'IS274 · OOAD & UML' },
  { id: 'IS264', label: 'IS264 · Databases' },
  { id: 'networking', label: 'Networking' },
  { id: 'CS243', label: 'CS243 · Comp Admin' },
  { id: 'IS237', label: 'IS237 · Algorithms' },
];

const QUICK_PROMPTS = [
  { label: 'PV vs FV (FN200)', course: 'FN200', prompt: 'Nielezee tofauti ya Present Value na Future Value na formula zake kwa mfano rahisi.' },
  { label: 'Simplex Cj − Zj', course: 'ST119', prompt: 'Nielezee jinsi ya kuchagua entering variable, pivot row na kuupdate tableau kwa kutumia Cj - Zj.' },
  { label: 'Software myths', course: 'IS274', prompt: 'Fupisha management, customer, na developer software myths za IS274 na mifano ya mtihani.' },
  { label: '1NF–3NF SQL', course: 'IS264', prompt: 'Eleza 1NF, 2NF na 3NF kwa mfano mfupi wa jedwali la chuo.' },
  { label: 'VLSM Subnetting', course: 'networking', prompt: 'Nipe hatua rahisi za kufanya VLSM subnetting kwa mtihani wa Networking.' },
];

const WELCOME_MSG = {
  id: 'welcome',
  role: 'assistant',
  text: 'Karibu StudyDesk AI (EC2 n8n)! Niulize swali lolote la FN200 Finance, ST119 Simplex, IS274 OOAD, IS264 SQL, Networking, CS243 au IS237 — kwa Swanglish au English.',
  model: 'n8n-ec2',
};

const LOCAL_NOTES_KEY = 'studydesk:web-notes-v1';

function readLocalNotes() {
  try {
    const raw = JSON.parse(localStorage.getItem(LOCAL_NOTES_KEY) || '[]');
    return Array.isArray(raw) ? raw : [];
  } catch { return []; }
}

export default function StudyAi({ authState, onOpenAuth }) {
  const { user, getIdToken } = authState;
  const [tab, setTab] = useState('tutor');
  const [language, setLanguage] = useState('sw');
  const [course, setCourse] = useState('');

  // Tutor state
  const [prompt, setPrompt] = useState('');
  const [attachedNoteId, setAttachedNoteId] = useState('');
  const [messages, setMessages] = useState([WELCOME_MSG]);
  const [recentHistory, setRecentHistory] = useState([]);
  const [tutorBusy, setTutorBusy] = useState(false);
  const [tutorError, setTutorError] = useState('');
  const [copiedId, setCopiedId] = useState('');
  const feedRef = useRef(null);

  // Analyzer state
  const [analyzeTitle, setAnalyzeTitle] = useState('');
  const [analyzeCourse, setAnalyzeCourse] = useState('FN200');
  const [analyzeText, setAnalyzeText] = useState('');
  const [analyzeBusy, setAnalyzeBusy] = useState(false);
  const [analyzeError, setAnalyzeError] = useState('');
  const [analyzeKit, setAnalyzeKit] = useState(null);

  // Synced notes state
  const [notes, setNotes] = useState(readLocalNotes);
  const [noteCourse, setNoteCourse] = useState('FN200');
  const [noteTitle, setNoteTitle] = useState('');
  const [noteBody, setNoteBody] = useState('');
  const [notePinned, setNotePinned] = useState(false);
  const [noteBusy, setNoteBusy] = useState(false);

  useEffect(() => {
    if (feedRef.current) {
      feedRef.current.scrollTop = feedRef.current.scrollHeight;
    }
  }, [messages, tutorBusy]);

  useEffect(() => {
    if (!user?.uid) {
      setNotes(readLocalNotes());
      setRecentHistory([]);
      return undefined;
    }
    const unsubNotes = subscribeCloudNotes(user.uid, (items) => {
      setNotes(items);
      try { localStorage.setItem(LOCAL_NOTES_KEY, JSON.stringify(items)); } catch {}
    });
    const unsubChats = subscribeAiChats(user.uid, setRecentHistory);
    return () => {
      unsubNotes();
      unsubChats();
    };
  }, [user?.uid]);

  async function copyReply(id, text) {
    try {
      await navigator.clipboard.writeText(text);
      setCopiedId(id);
      setTimeout(() => setCopiedId((curr) => (curr === id ? '' : curr)), 1800);
    } catch {}
  }

  async function sendTutorMessage(customText = '', customCourse = '') {
    const text = (customText || prompt).trim();
    const targetCourse = customCourse || course;
    if (!text || tutorBusy) return;
    setPrompt('');
    setTutorError('');
    setTutorBusy(true);

    const attached = notes.find((n) => n.id === attachedNoteId);
    const nextUserMsg = { id: generateDocId(), role: 'user', text };
    const nextFeed = [...messages, nextUserMsg];
    setMessages(nextFeed);

    try {
      const idToken = user ? await getIdToken() : '';
      const historyPayload = nextFeed
        .filter((m) => m.id !== 'welcome')
        .slice(-6)
        .map((m) => ({ role: m.role, content: m.text }));
      const res = await askStudyTutor({
        message: text,
        course: targetCourse,
        context: attached ? `${attached.title}\n${attached.body}` : '',
        history: historyPayload.slice(0, -1),
        language,
        idToken,
      });
      if (!res?.success) {
        throw new Error(res?.reply || 'AI tutor could not reply right now.');
      }
      const replyMsg = {
        id: generateDocId(),
        role: 'assistant',
        text: res.reply,
        model: res.model || 'n8n-ec2',
      };
      setMessages((prev) => [...prev, replyMsg]);
      if (user?.uid) {
        await saveAiChat(user.uid, {
          id: replyMsg.id,
          mode: 'tutor',
          course: targetCourse || 'general',
          prompt: text,
          reply: res.reply,
          model: res.model || 'n8n-ec2',
          createdAt: Date.now(),
        }).catch(() => {});
      }
    } catch (err) {
      setTutorError(err?.message || 'Could not reach EC2 n8n AI hub.');
    } finally {
      setTutorBusy(false);
    }
  }

  async function runNoteAnalyzer(customTitle = '', customCourse = '', customText = '') {
    const bodyText = (customText || analyzeText).trim();
    if (!bodyText || analyzeBusy) {
      setAnalyzeError('Paste lecture notes or pick a saved class note to generate a Summary + Quiz.');
      return;
    }
    setAnalyzeBusy(true);
    setAnalyzeError('');
    try {
      const idToken = user ? await getIdToken() : '';
      const res = await analyzeStudyMaterial({
        fileName: (customTitle || analyzeTitle || 'Class notes').trim(),
        course: customCourse || analyzeCourse || 'UAUT BIT Year 2',
        language,
        extractedText: bodyText,
        idToken,
      });
      if (!res?.success) {
        throw new Error(res?.reply || 'Could not generate study kit right now.');
      }
      setAnalyzeKit(res);
    } catch (err) {
      setAnalyzeError(err?.message || 'Analyzer request failed.');
    } finally {
      setAnalyzeBusy(false);
    }
  }

  async function handleSaveNote(event) {
    event.preventDefault();
    if (!noteTitle.trim() && !noteBody.trim()) return;
    setNoteBusy(true);
    const entry = {
      id: generateDocId(),
      course: noteCourse || 'general',
      title: noteTitle.trim() || `${noteCourse} note`,
      body: noteBody.trim(),
      pinned: notePinned,
      createdAt: Date.now(),
      updatedAt: Date.now(),
    };
    try {
      if (user?.uid) {
        await saveCloudNote(user.uid, entry);
      } else {
        const next = [entry, ...notes];
        setNotes(next);
        try { localStorage.setItem(LOCAL_NOTES_KEY, JSON.stringify(next)); } catch {}
      }
      setNoteTitle('');
      setNoteBody('');
      setNotePinned(false);
    } finally {
      setNoteBusy(false);
    }
  }

  async function handleDeleteNote(id) {
    if (user?.uid) {
      await removeCloudNote(user.uid, id);
    } else {
      const next = notes.filter((n) => n.id !== id);
      setNotes(next);
      try { localStorage.setItem(LOCAL_NOTES_KEY, JSON.stringify(next)); } catch {}
    }
  }

  return (
    <>
      <section className="hero secondary-hero ai-hero" aria-labelledby="page-title">
        <div className="hero-copy">
          <span className="hero-label"><Sparkles size={16} /> EC2 N8N AI HUB · CLOUD SYNC</span>
          <h1 id="page-title">StudyDesk AI<span>.</span></h1>
          <p>Swanglish & English step-by-step tutor, instant note quizzes, and real-time class notes synced with your Android APK.</p>
          <div className="hero-meta">
            <Cloud size={15} /> {user ? `Synced as ${user.email || user.displayName}` : 'Sign in for cloud sync across Web & APK'}
          </div>
        </div>
        <div className="hero-emblem" aria-hidden="true"><Sparkles size={142} strokeWidth={1.15} /></div>
      </section>

      <div className="ai-hub-bar">
        <div className="ai-hub-tabs" role="tablist" aria-label="StudyDesk AI tools">
          <button type="button" role="tab" className="ai-tab-btn" aria-selected={tab === 'tutor'} onClick={() => setTab('tutor')}>
            <Sparkles size={15} aria-hidden="true" /> <span>AI Tutor</span>
          </button>
          <button type="button" role="tab" className="ai-tab-btn" aria-selected={tab === 'analyzer'} onClick={() => setTab('analyzer')}>
            <FileSearch size={15} aria-hidden="true" /> <span>Quiz Maker</span>
          </button>
          <button type="button" role="tab" className="ai-tab-btn" aria-selected={tab === 'notes'} onClick={() => setTab('notes')}>
            <NotebookPen size={15} aria-hidden="true" /> <span>Notes ({notes.length})</span>
          </button>
        </div>

        {tab === 'tutor' && messages.length > 1 && (
          <button type="button" className="sd-btn-sm" onClick={() => { setMessages([WELCOME_MSG]); setTutorError(''); }}>
            <RotateCcw size={14} aria-hidden="true" /> New chat
          </button>
        )}
      </div>

      {tab === 'tutor' && (
        <div className="ai-grid">
          <section className="ai-panel" aria-label="AI Tutor chat">
            <div className="ai-controls-row">
              <select aria-label="Course focus" className="sd-select" value={course} onChange={(e) => setCourse(e.target.value)}>
                {COURSE_OPTIONS.map((c) => <option key={c.id} value={c.id}>{c.label}</option>)}
              </select>
              <select aria-label="Tutor language" className="sd-select" value={language} onChange={(e) => setLanguage(e.target.value)}>
                <option value="sw">Swanglish (SW + EN)</option>
                <option value="en">English</option>
              </select>
              {notes.length > 0 && (
                <select aria-label="Attach synced note" className="sd-select" value={attachedNoteId} onChange={(e) => setAttachedNoteId(e.target.value)}>
                  <option value="">Attach note (optional)</option>
                  {notes.map((n) => <option key={n.id} value={n.id}>Note: {n.title}</option>)}
                </select>
              )}
            </div>

            <div className="ai-chips">
              {QUICK_PROMPTS.map((q) => (
                <button
                  key={q.label}
                  type="button"
                  className="ai-chip"
                  disabled={tutorBusy}
                  onClick={() => {
                    setCourse(q.course);
                    sendTutorMessage(q.prompt, q.course);
                  }}
                >
                  {q.label}
                </button>
              ))}
            </div>

            <div className="ai-chat-feed" ref={feedRef} aria-live="polite">
              {messages.map((m) => (
                <div key={m.id} className={`ai-bubble ${m.role}`}>
                  <div className="ai-bubble-meta">
                    <span>{m.role === 'user' ? 'You' : 'StudyDesk AI'}</span>
                    <span style={{ display: 'inline-flex', alignItems: 'center', gap: 6 }}>
                      {m.model && <span>{m.model}</span>}
                      {m.role === 'assistant' && m.id !== 'welcome' && (
                        <button type="button" className="sd-btn-sm" style={{ minHeight: 24, padding: '2px 7px', fontSize: 11 }} onClick={() => copyReply(m.id, m.text)}>
                          {copiedId === m.id ? <Check size={12} /> : <Copy size={12} />}
                          <span>{copiedId === m.id ? 'Copied' : 'Copy'}</span>
                        </button>
                      )}
                    </span>
                  </div>
                  <p className="ai-bubble-text">{m.text}</p>
                </div>
              ))}
              {tutorBusy && (
                <div className="ai-bubble">
                  <span className="sd-status-line"><Loader2 size={15} /> Thinking via EC2 n8n…</span>
                </div>
              )}
            </div>

            {tutorError && <p className="sd-alert" role="alert">{tutorError}</p>}

            <form className="ai-composer" onSubmit={(e) => { e.preventDefault(); sendTutorMessage(); }}>
              <textarea
                className="sd-textarea"
                aria-label="Ask StudyDesk AI"
                placeholder="Uliza chochote (mfano: Nisaidie kukokotoa NPV, au eleza pivot ya Simplex hatua kwa hatua)…"
                value={prompt}
                onChange={(e) => setPrompt(e.target.value)}
                onKeyDown={(e) => {
                  if ((e.ctrlKey || e.metaKey) && e.key === 'Enter') {
                    e.preventDefault();
                    sendTutorMessage();
                  }
                }}
              />
              <div className="ai-composer-foot">
                <span className="sd-status-line"><BookOpen size={15} /> EC2 n8n · Groq + Gemini</span>
                <button className="button primary" type="submit" disabled={tutorBusy || !prompt.trim()}>
                  <Send size={15} aria-hidden="true" /> Ask AI Tutor
                </button>
              </div>
            </form>
          </section>

          <aside className="ai-panel" aria-label="Saved AI sessions">
            <div className="ai-panel-head">
              <h3>Recent synced chats</h3>
            </div>
            {!user ? (
              <>
                <p className="note-body-preview">Sign in to save your AI explanations and access them across your Android APK and browser.</p>
                <button className="button secondary" type="button" onClick={onOpenAuth}>Sign in to sync</button>
              </>
            ) : recentHistory.length === 0 ? (
              <p className="note-body-preview">Your saved AI tutor questions will appear here automatically.</p>
            ) : (
              <div className="notes-list">
                {recentHistory.slice(0, 6).map((item) => (
                  <button
                    type="button"
                    className="note-card"
                    style={{ textAlign: 'left' }}
                    key={item.id}
                    onClick={() => setMessages([
                      WELCOME_MSG,
                      { id: `${item.id}-u`, role: 'user', text: item.prompt },
                      { id: item.id, role: 'assistant', text: item.reply, model: item.model },
                    ])}
                  >
                    <div className="note-card-head">
                      <span className="vault-badge">{item.course}</span>
                      <span className="vault-meta">{item.model}</span>
                    </div>
                    <strong>{item.prompt.slice(0, 88)}</strong>
                    <p className="note-body-preview">{item.reply.slice(0, 120)}…</p>
                  </button>
                ))}
              </div>
            )}
          </aside>
        </div>
      )}

      {tab === 'analyzer' && (
        <div className="ai-grid">
          <section className="ai-panel" aria-label="AI Notes Analyzer">
            <h3>Paste lecture notes → Summary & 5-Question Quiz</h3>
            <p className="note-body-preview">
              Want to scan a full PDF or whiteboard photo? Upload it in <strong>Files → My cloud study files</strong> and tap <strong>AI Summary & Quiz</strong>.
            </p>
            <div className="ai-controls-row">
              <input
                className="sd-input"
                style={{ flex: '2 1 180px' }}
                placeholder="Topic or lecture title (e.g. FN200 Risk & Return)"
                value={analyzeTitle}
                onChange={(e) => setAnalyzeTitle(e.target.value)}
              />
              <select className="sd-select" value={analyzeCourse} onChange={(e) => setAnalyzeCourse(e.target.value)}>
                {COURSE_OPTIONS.filter((c) => c.id).map((c) => <option key={c.id} value={c.id}>{c.id}</option>)}
              </select>
              <select className="sd-select" value={language} onChange={(e) => setLanguage(e.target.value)}>
                <option value="sw">Swanglish</option>
                <option value="en">English</option>
              </select>
            </div>
            <textarea
              className="sd-textarea"
              style={{ minHeight: 150 }}
              placeholder="Paste your class notes, handout excerpt, or revision text here…"
              value={analyzeText}
              onChange={(e) => setAnalyzeText(e.target.value)}
            />
            {analyzeError && <p className="sd-alert" role="alert">{analyzeError}</p>}
            <button
              className="button primary"
              type="button"
              disabled={analyzeBusy || !analyzeText.trim()}
              onClick={() => runNoteAnalyzer()}
            >
              {analyzeBusy ? <Loader2 size={16} /> : <Sparkles size={16} />}
              <span>{analyzeBusy ? 'Generating Study Kit…' : 'Generate Summary, Key Points & Quiz'}</span>
            </button>

            {analyzeKit && <StudyKitViewer kit={analyzeKit} />}
          </section>

          <aside className="ai-panel">
            <h3>Quick-analyze a saved note</h3>
            {notes.length === 0 ? (
              <p className="note-body-preview">Save a class note in the Notes tab to quiz yourself with one click.</p>
            ) : (
              <div className="notes-list">
                {notes.slice(0, 8).map((n) => (
                  <button
                    key={n.id}
                    type="button"
                    className="note-card"
                    style={{ textAlign: 'left' }}
                    onClick={() => {
                      setAnalyzeTitle(n.title);
                      setAnalyzeCourse(n.course);
                      setAnalyzeText(n.body);
                      runNoteAnalyzer(n.title, n.course, n.body);
                    }}
                  >
                    <span className="vault-badge">{n.course}</span>
                    <strong>{n.title}</strong>
                    <span className="vault-meta">Tap to generate summary & quiz</span>
                  </button>
                ))}
              </div>
            )}
          </aside>
        </div>
      )}

      {tab === 'notes' && (
        <div className="ai-grid">
          <section className="ai-panel" aria-label="Create class note">
            <h3>{user ? 'Synced Class Notes (Web ↔ APK)' : 'Local Class Notes (Sign in to sync)'}</h3>
            <form className="ai-composer" style={{ borderTop: 0, paddingTop: 0 }} onSubmit={handleSaveNote}>
              <div className="ai-controls-row">
                <select className="sd-select" value={noteCourse} onChange={(e) => setNoteCourse(e.target.value)}>
                  {COURSE_OPTIONS.filter((c) => c.id).map((c) => <option key={c.id} value={c.id}>{c.id}</option>)}
                </select>
                <input
                  className="sd-input"
                  style={{ flex: '2 1 180px' }}
                  placeholder="Note title (e.g. Simplex Big-M reminder)"
                  value={noteTitle}
                  onChange={(e) => setNoteTitle(e.target.value)}
                />
                <label className="sd-btn-sm" style={{ cursor: 'pointer' }}>
                  <input type="checkbox" checked={notePinned} onChange={(e) => setNotePinned(e.target.checked)} />
                  <Pin size={14} /> Pin
                </label>
              </div>
              <textarea
                className="sd-textarea"
                placeholder="Write lecture notes, key formulas, or lecturer hints…"
                value={noteBody}
                onChange={(e) => setNoteBody(e.target.value)}
              />
              <button className="button primary" type="submit" disabled={noteBusy || (!noteTitle.trim() && !noteBody.trim())}>
                <Plus size={16} aria-hidden="true" /> {noteBusy ? 'Saving…' : 'Save note'}
              </button>
            </form>
          </section>

          <aside className="ai-panel">
            <h3>Saved notes ({notes.length})</h3>
            {notes.length === 0 ? (
              <p className="note-body-preview">No class notes yet.</p>
            ) : (
              <div className="notes-list">
                {notes.map((n) => (
                  <article className="note-card" key={n.id}>
                    <div className="note-card-head">
                      <span className="vault-badge">{n.course}{n.pinned ? ' · Pinned' : ''}</span>
                      <div className="vault-actions">
                        <button
                          type="button"
                          className="sd-btn-sm"
                          onClick={() => {
                            setTab('analyzer');
                            setAnalyzeTitle(n.title);
                            setAnalyzeCourse(n.course);
                            setAnalyzeText(n.body);
                            runNoteAnalyzer(n.title, n.course, n.body);
                          }}
                        >
                          <Sparkles size={13} /> Quiz me
                        </button>
                        <button type="button" className="sd-btn-sm" onClick={() => handleDeleteNote(n.id)}>
                          <Trash2 size={13} />
                        </button>
                      </div>
                    </div>
                    <strong>{n.title}</strong>
                    <p className="note-body-preview">{n.body}</p>
                  </article>
                ))}
              </div>
            )}
          </aside>
        </div>
      )}
    </>
  );
}
