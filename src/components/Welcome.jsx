import { useEffect } from 'react';
import { BookOpen, Monitor, Moon, RotateCcw, Sun } from 'lucide-react';
import { Modal } from './ui.jsx';
import DeskArt from './effects/DeskArt.jsx';

const introKey = 'studydesk:welcome-seen:v2';

export function shouldPlayWelcome(page, reduceMotion) {
  if (page !== 'home' || reduceMotion) return false;
  try { return sessionStorage.getItem(introKey) !== '1'; }
  catch { return false; }
}

export function Welcome({ onFinish }) {
  useEffect(() => {
    try { sessionStorage.setItem(introKey, '1'); } catch { /* Not required to enter. */ }
    // Animationend normally removes the overlay. The timeout is a backstop
    // for CSS being disabled or the browser never dispatching the event.
    const timer = setTimeout(onFinish, 1550);
    return () => clearTimeout(timer);
  }, [onFinish]);
  return <div
    className="launch-scene" aria-hidden="true" data-welcome
    onAnimationEnd={(event) => { if (event.target === event.currentTarget) onFinish(); }}
  >
    <DeskArt variant="launch" className="launch-art" />
    <div className="launch-lockup">
      <span className="launch-mark"><BookOpen size={32} strokeWidth={1.65} /></span>
      <p className="launch-name">StudyDesk</p>
      <p className="launch-label">Karibu, Mwijay</p>
    </div>
  </div>;
}

const options = [
  { id: 'light', name: 'Light', Icon: Sun },
  { id: 'dark', name: 'Dark', Icon: Moon },
  { id: 'system', name: 'System', Icon: Monitor },
];

export function AppearanceDialog({ appearance, choose, reduceMotion, replay, onClose }) {
  return <Modal title="Appearance" label="StudyDesk" onClose={onClose}>
    <p className="guide-intro">Light is the default. You can change it for this device.</p>
    <div className="appearance-options" role="group" aria-label="Color theme">
      {options.map(({ id, name, Icon }) => <button
        className="appearance-option" key={id} type="button" aria-pressed={appearance === id} onClick={() => choose(id)}
      ><Icon size={20} aria-hidden="true" />{name}</button>)}
    </div>
    <div className="appearance-motion">
      <div><strong>Welcome animation</strong><p>{reduceMotion ? 'Your device has reduced motion on.' : 'Plays the first time you open this tab.'}</p></div>
      <button className="button secondary" type="button" disabled={reduceMotion} onClick={replay}><RotateCcw size={15} aria-hidden="true" /> Replay</button>
    </div>
  </Modal>;
}
