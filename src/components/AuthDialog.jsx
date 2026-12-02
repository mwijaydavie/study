import { useState } from 'react';
import { Cloud, LogIn, LogOut, Mail, ShieldCheck } from 'lucide-react';
import { Modal } from './ui.jsx';

export default function AuthDialog({ authState, onClose }) {
  const { user, signInWithGoogle, signInWithEmail, registerWithEmail, signOut } = authState;
  const [tab, setTab] = useState('signin');
  const [name, setName] = useState('Mwijay Davie');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');

  async function run(task) {
    setBusy(true);
    setError('');
    try {
      await task();
      onClose();
    } catch (err) {
      const code = err?.code || '';
      if (code.includes('popup-closed')) setError('Google sign-in window was closed before completing.');
      else if (code.includes('invalid-credential') || code.includes('wrong-password')) setError('Email or password does not match.');
      else if (code.includes('email-already-in-use')) setError('An account with that email already exists. Switch to Sign in.');
      else if (code.includes('weak-password')) setError('Choose a password with at least 6 characters.');
      else setError(err?.message || 'Could not sign in right now. Check your internet connection.');
    } finally {
      setBusy(false);
    }
  }

  function handleSubmit(event) {
    event.preventDefault();
    if (!email.trim() || !password) {
      setError('Enter both email and password.');
      return;
    }
    if (tab === 'register') {
      run(() => registerWithEmail(email, password, name));
    } else {
      run(() => signInWithEmail(email, password));
    }
  }

  return (
    <Modal label="STUDYDESK CLOUD ACCOUNT" title={user ? 'Cloud sync connected' : 'Sign in to StudyDesk Cloud'} onClose={onClose}>
      <div className="auth-dialog-stack">
        {user ? (
          <>
            <div className="sd-alert">
              <p><strong>{user.displayName || 'StudyDesk Owner'}</strong></p>
              <p>{user.email || user.uid}</p>
            </div>
            <p className="guide-intro">
              Your Study Plan checklist, Class Notes, Cloudinary uploads, and AI study kits sync automatically between the Web PWA and your Android APK via Firebase (`studydesk-uaut`).
            </p>
            <div className="sd-status-line">
              <ShieldCheck size={16} aria-hidden="true" /> Owner-only Firestore security rules active
            </div>
            <button
              className="button secondary"
              type="button"
              disabled={busy}
              onClick={() => run(() => signOut())}
            >
              <LogOut size={16} aria-hidden="true" /> Sign out
            </button>
          </>
        ) : (
          <>
            <p className="guide-intro">
              Sign in to sync notes, study plan progress, and Cloudinary study files across your Android APK and Web workspace. Offline study always works even when signed out.
            </p>
            <button
              className="button primary"
              type="button"
              disabled={busy}
              onClick={() => run(() => signInWithGoogle())}
            >
              <Cloud size={17} aria-hidden="true" /> Continue with Google
            </button>

            <div className="sd-divider">or use email & password</div>

            <div className="auth-tabs" role="tablist" aria-label="Email authentication mode">
              <button type="button" role="tab" aria-selected={tab === 'signin'} onClick={() => { setTab('signin'); setError(''); }}>Sign in</button>
              <button type="button" role="tab" aria-selected={tab === 'register'} onClick={() => { setTab('register'); setError(''); }}>Create account</button>
            </div>

            <form className="auth-dialog-stack" onSubmit={handleSubmit}>
              {tab === 'register' && (
                <div className="sd-field">
                  <label htmlFor="sd-auth-name">Display name</label>
                  <input id="sd-auth-name" className="sd-input" value={name} onChange={(e) => setName(e.target.value)} maxLength={80} />
                </div>
              )}
              <div className="sd-field">
                <label htmlFor="sd-auth-email">Email</label>
                <input id="sd-auth-email" className="sd-input" type="email" required value={email} onChange={(e) => setEmail(e.target.value)} placeholder="you@gmail.com" />
              </div>
              <div className="sd-field">
                <label htmlFor="sd-auth-password">Password</label>
                <input id="sd-auth-password" className="sd-input" type="password" required minLength={6} value={password} onChange={(e) => setPassword(e.target.value)} placeholder="At least 6 characters" />
              </div>
              {error && <p className="sd-alert" role="alert">{error}</p>}
              <button className="button secondary" type="submit" disabled={busy}>
                {tab === 'register' ? <Mail size={16} aria-hidden="true" /> : <LogIn size={16} aria-hidden="true" />}
                <span>{busy ? 'Working…' : tab === 'register' ? 'Create StudyDesk account' : 'Sign in with email'}</span>
              </button>
            </form>
          </>
        )}
      </div>
    </Modal>
  );
}
