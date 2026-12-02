import { useCallback, useEffect, useRef, useState } from 'react';
import { createRoot } from 'react-dom/client';
import { ArrowDownToLine, ArrowUpRight, BookOpen, CalendarDays, Check, ChevronRight, CircleCheck, Cloud, CloudDownload, FolderOpen, Globe2, GraduationCap, House, Info, ListChecks, Moon, RefreshCw, Share, Smartphone, Sparkles, Sun, WifiOff } from 'lucide-react';
import '@fontsource-variable/plus-jakarta-sans/wght.css';
import '@fontsource-variable/space-grotesk/wght.css';
import './styles.css';
import './studio.css';
import './worked-practice.css';
import './cloud-ai.css';
import { courses, eatClock } from './schedule.js';
import { useOffline } from './hooks/useOffline.js';
import { useAppearance, useMedia } from './hooks/useAppearance.js';
import { useAuth } from './hooks/useAuth.js';
import { Modal } from './components/ui.jsx';
import Timetable from './components/Timetable.jsx';
import StudyPlan from './components/StudyPlan.jsx';
import Materials from './components/Materials.jsx';
import Home from './components/Home.jsx';
import StudyAi from './components/StudyAi.jsx';
import AuthDialog from './components/AuthDialog.jsx';
import { AppearanceDialog, Welcome, shouldPlayWelcome } from './components/Welcome.jsx';

const navigation = [
  { id: 'home', title: 'Home', shortTitle: 'Home', icon: House },
  { id: 'timetable', title: 'Timetable', shortTitle: 'Classes', icon: CalendarDays },
  { id: 'plan', title: 'Study plan', shortTitle: 'Plan', icon: ListChecks },
  { id: 'materials', title: 'Materials', shortTitle: 'Files', icon: FolderOpen },
  { id: 'ai', title: 'AI Coach', shortTitle: 'AI', icon: Sparkles },
];
const standalone = () => matchMedia('(display-mode: standalone)').matches || window.navigator.standalone === true;
const insideFrame = window.top !== window.self;

function readRoute() {
  const [page, folder, guide] = location.hash.slice(1).split('/');
  const current = navigation.find((item) => item.id === page) ?? navigation[0];
  const selected = current.id === 'materials' && [...Object.keys(courses), 'networking', 'simplex', 'tools'].includes(folder) ? folder : '';
  return { current, selected, guide: selected ? guide : undefined };
}

function Brand({ offlineReady = false }) {
  return <a className="brand" href="#home" aria-label={offlineReady ? 'StudyDesk home · Offline ready' : 'StudyDesk home'}>
    <span className="brand-icon" aria-hidden="true"><BookOpen size={22} strokeWidth={1.65} /></span>
    <span><strong>StudyDesk<span>.</span></strong><small className={offlineReady ? 'brand-ready' : undefined}>{offlineReady ? <><CircleCheck size={11} aria-hidden="true" /> OFFLINE READY</> : 'STUDY WORKSPACE'}</small></span>
  </a>;
}

function Navigation({ active, mobile = false }) {
  return <nav aria-label={mobile ? 'Main navigation' : 'Workspace'} className={mobile ? 'mobile-nav' : 'side-nav'}>
    {navigation.map(({ id, title, shortTitle, icon: Icon }) => <a key={id} href={`#${id}`} aria-current={active === id ? 'page' : undefined} aria-label={title}>
      <span className="nav-icon"><Icon size={mobile ? 18 : 19} /></span><span>{mobile ? shortTitle : title}</span>{!mobile && active === id && <ChevronRight className="nav-chevron" size={16} />}
    </a>)}
  </nav>;
}

function Sidebar({ active, user, onOpenAuth }) {
  const initials = (user?.displayName || 'Mwijay Davie').split(/\s+/).slice(0, 2).map((w) => w[0]?.toUpperCase() || '').join('') || 'MD';
  return <aside className="sidebar" aria-label="StudyDesk workspace">
    <Brand />
    <p className="side-label">WORKSPACE</p>
    <Navigation active={active} />
    <div className="sidebar-bottom">
      <div className="semester-tag"><span className="square-icon"><GraduationCap size={19} /></span><div><strong>BIT Year 2</strong><span>UAUT · Semester 1</span></div></div>
      <button type="button" className="profile" style={{ width: '100%', textAlign: 'left', background: 'transparent', border: 0 }} onClick={onOpenAuth}>
        <span className="avatar">{initials}</span>
        <div><strong>{user?.displayName || 'Mwijay Davie'}</strong><span>{user ? 'Cloud sync on' : 'Sign in to sync'}</span></div>
      </button>
    </div>
  </aside>;
}

const offlineCopy = {
  ready: { icon: CircleCheck, title: 'Offline ready', description: 'Your timetable, plan, guides, and app downloads are saved on this device. Recent changes won’t appear until you reconnect.' },
  preparing: { icon: CloudDownload, title: 'Preparing offline copy', description: 'Keep StudyDesk open and online until you see Offline ready.' },
  'not-ready': { icon: Info, title: 'Offline copy not confirmed', description: 'Open StudyDesk directly in your browser while online. Reload or install an available app update, then check for Offline ready.' },
  unavailable: { icon: Info, title: 'Offline setup unavailable here', description: 'Use the production site over HTTPS, directly in your phone browser.' },
};

function InstallDialog({ installed, offlineStatus, onClose }) {
  const { icon: OfflineIcon, title, description } = offlineCopy[offlineStatus];
  return <Modal title={installed ? 'StudyDesk is installed' : 'Add StudyDesk to your home screen'} label="Install app" onClose={onClose}>
    {installed ? <p className="guide-intro">You can open StudyDesk from your app icon without going through your browser.</p> : <>
      <p className="guide-intro">Open your study space in one tap. There’s nothing to download from an app store.</p>
      {insideFrame && <a className="button primary open-direct" target="_blank" rel="noopener noreferrer" href={window.location.href}>Open StudyDesk in your browser <ArrowUpRight size={16} /></a>}
      <div className="install-steps">
        <div><span className="square-icon tone-violet"><Smartphone size={20} /></span><div><h3>Android · Chrome</h3><p>Open Chrome’s ⋮ menu, choose <strong>Install app</strong> or <strong>Add to Home screen</strong>, then confirm.</p></div></div>
        <div><span className="square-icon tone-blue"><Share size={20} /></span><div><h3>iPhone · Safari</h3><p>Tap <strong>Share</strong>, scroll to <strong>Add to Home Screen</strong>, then tap <strong>Add</strong>.</p></div></div>
      </div>
      <p className="fine-print">Open from the home-screen icon while online once. If you’re using the Arena preview, its URL may not be permanent.</p>
    </>}
    <div className="offline-check" data-status={offlineStatus} role="status">
      <span className={`square-icon ${offlineStatus === 'ready' ? 'tone-green' : 'tone-blue'}`}><OfflineIcon size={19} aria-hidden="true" /></span>
      <div><strong>{title}</strong><p>{description}</p></div>
    </div>
  </Modal>;
}

function UpdateNotice({ state, onUpdate }) {
  return <div className="update-banner">
    <div><RefreshCw size={17} aria-hidden="true" /><p role="status">{state === 'retry' ? 'Couldn’t apply the update. Your saved version is still available.' : 'A new StudyDesk version has been saved on this device.'}</p></div>
    <button className="button secondary" type="button" onClick={onUpdate} disabled={state === 'applying'}>{state === 'applying' ? 'Updating…' : state === 'retry' ? 'Try again' : 'Update now'}</button>
  </div>;
}

function App() {
  const [{ current, selected, guide }, setRoute] = useState(readRoute);
  const { appearance, theme, choose } = useAppearance();
  const authState = useAuth();
  const reduceMotion = useMedia('(prefers-reduced-motion: reduce)');
  const [showAppearance, setShowAppearance] = useState(false);
  const [showAuth, setShowAuth] = useState(false);
  const [welcome, setWelcome] = useState(() => shouldPlayWelcome(current.id, reduceMotion));
  const finishWelcome = useCallback(() => setWelcome(false), []);
  useEffect(() => {
    if (reduceMotion || current.id !== 'home') finishWelcome();
  }, [current.id, finishWelcome, reduceMotion]);
  const [clock, setClock] = useState(eatClock);
  const [online, setOnline] = useState(navigator.onLine);
  const [showInstall, setShowInstall] = useState(false);
  const [installed, setInstalled] = useState(standalone);
  const { status: offlineStatus, updateReady, updateState, applyUpdate } = useOffline();
  const offlineReady = offlineStatus === 'ready';
  const installPrompt = useRef(null);

  useEffect(() => {
    const onHashChange = () => setRoute(readRoute());
    window.addEventListener('hashchange', onHashChange);
    return () => window.removeEventListener('hashchange', onHashChange);
  }, []);
  useEffect(() => {
    document.title = `${current.title} · StudyDesk`;
    window.scrollTo(0, 0);
  }, [current.id, current.title]);
  useEffect(() => {
    const refresh = () => setClock(eatClock());
    const interval = window.setInterval(refresh, 15_000);
    window.addEventListener('focus', refresh);
    document.addEventListener('visibilitychange', refresh);
    return () => {
      clearInterval(interval);
      window.removeEventListener('focus', refresh);
      document.removeEventListener('visibilitychange', refresh);
    };
  }, []);
  useEffect(() => {
    const connection = () => setOnline(navigator.onLine);
    const onPrompt = (event) => { event.preventDefault(); installPrompt.current = event; };
    const onInstalled = () => { setInstalled(true); installPrompt.current = null; };
    window.addEventListener('online', connection);
    window.addEventListener('offline', connection);
    window.addEventListener('beforeinstallprompt', onPrompt);
    window.addEventListener('appinstalled', onInstalled);
    return () => {
      window.removeEventListener('online', connection);
      window.removeEventListener('offline', connection);
      window.removeEventListener('beforeinstallprompt', onPrompt);
      window.removeEventListener('appinstalled', onInstalled);
    };
  }, []);
  async function install() {
    const prompt = installPrompt.current;
    if (!prompt || installed || insideFrame) { setShowInstall(true); return; }
    installPrompt.current = null;
    try {
      await prompt.prompt();
      if ((await prompt.userChoice).outcome === 'accepted') setInstalled(true);
    } catch { setShowInstall(true); }
  }

  function replayWelcome() {
    setShowAppearance(false);
    if (page !== 'home') {
      window.location.hash = 'home';
      setRoute(readRoute());
    }
    setWelcome(true);
  }

  const page = current.id;
  const ThemeIcon = theme === 'dark' ? Moon : Sun;
  return <div className="app-shell">
    <a href="#main-content" className="skip-link" onClick={(event) => { event.preventDefault(); document.getElementById('main-content').focus(); }}>Skip to main content</a>
    <Sidebar active={page} user={authState.user} onOpenAuth={() => setShowAuth(true)} />
    <div className="app-workspace">
      <header className="topbar">
        <div className="topbar-inner">
          <div className="mobile-brand"><Brand offlineReady={offlineReady} /></div>
          <div className="breadcrumbs"><span>Workspace</span><ChevronRight size={15} /><strong>{current.title}</strong></div>
          <div className="topbar-actions">
            <span className="timezone-label" title="East Africa Time, UTC+3"><Globe2 size={16} /> Dar es Salaam <span className="inline-dot" /> EAT</span>
            {offlineReady && <span className="offline-badge" role="status" title="The current version is saved on this device"><CircleCheck size={15} aria-hidden="true" /> Offline ready</span>}
            <button className="auth-pill" type="button" onClick={() => setShowAuth(true)}>
              {authState.user ? (
                <>
                  <span className="auth-avatar">{(authState.user.displayName || authState.user.email || 'M')[0].toUpperCase()}</span>
                  <span>Synced</span>
                </>
              ) : (
                <>
                  <Cloud size={15} aria-hidden="true" />
                  <span>Sign in</span>
                </>
              )}
            </button>
            <button className="toolbar-icon" type="button" aria-label="Appearance" title="Appearance" onClick={() => setShowAppearance(true)}><ThemeIcon size={18} aria-hidden="true" /></button>
            <button className="button install-button" type="button" onClick={install} aria-label={installed ? 'App installed' : 'Install app'}>
              {installed ? <Check size={17} /> : <ArrowDownToLine size={17} />}<span>{installed ? 'App installed' : 'Install app'}</span>
            </button>
          </div>
        </div>
      </header>
      <main className="workspace-content" id="main-content" tabIndex={-1}>
        {!online && <p className="offline-banner" role="status"><WifiOff size={17} aria-hidden="true" /> {offlineReady ? 'You’re offline. Your saved schedule and study guides are available.' : 'You’re offline. This device’s offline copy hasn’t been confirmed.'}</p>}
        {updateReady && <UpdateNotice state={updateState} onUpdate={applyUpdate} />}
        <div className="page-enter" key={page}>
          {page === 'home' && <Home clock={clock} still={reduceMotion || welcome} />}
          {page === 'timetable' && <Timetable clock={clock} />}
          {page === 'plan' && <StudyPlan clock={clock} authState={authState} />}
          {page === 'materials' && <Materials selected={selected} routeGuide={guide} authState={authState} onOpenAuth={() => setShowAuth(true)} />}
          {page === 'ai' && <StudyAi authState={authState} onOpenAuth={() => setShowAuth(true)} />}
        </div>
        <footer className="page-footer"><span>StudyDesk <span className="inline-dot" /> UAUT BIT Year 2</span><span>Campus time · EAT (UTC+3)</span></footer>
      </main>
    </div>
    <Navigation active={page} mobile />
    {welcome && !reduceMotion && page === 'home' && <Welcome onFinish={finishWelcome} />}
    {showAppearance && <AppearanceDialog appearance={appearance} choose={choose} reduceMotion={reduceMotion} replay={replayWelcome} onClose={() => setShowAppearance(false)} />}
    {showAuth && <AuthDialog authState={authState} onClose={() => setShowAuth(false)} />}
    {showInstall && <InstallDialog installed={installed} offlineStatus={offlineStatus} onClose={() => setShowInstall(false)} />}
  </div>;
}

createRoot(document.getElementById('root')).render(<App />);
