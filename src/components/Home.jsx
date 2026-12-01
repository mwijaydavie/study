import {
  ArrowDownToLine, ArrowRight, ArrowUpRight, BookOpen, CalendarDays,
  Calculator, Clock3, FolderOpen, ListChecks, MapPin, Sparkles,
} from 'lucide-react';
import guides from '../data/guides.json';
import plan from '../data/plan.json';
import { courses, days, semester, sessionsFor, sessionTitle, upcomingSession } from '../schedule.js';
import DeskArt from './effects/DeskArt.jsx';
import { CourseIcon, downloads } from './ui.jsx';

const guideCount = Object.keys(guides).length;
const two = (number) => String(number).padStart(2, '0');

function CampusCard({ clock }) {
  const next = upcomingSession(clock);
  if (!next) return <article className="desk-card campus-card"><p>No activities listed in the weekly draft.</p></article>;
  const { session, offset, inProgress } = next;
  const day = offset === 0 ? 'Today' : offset === 1 ? 'Tomorrow' : days[session.day];
  return <article className="desk-card campus-card">
    <div className="desk-card-top">
      <CourseIcon code={session.code} />
      <span className="desk-overline"><span className="campus-signal" /> {inProgress ? 'Scheduled now' : 'Up next'}</span>
      {session.code && <span className="desk-code">{session.code}</span>}
    </div>
    <h3>{sessionTitle(session)}</h3>
    <div className="campus-meta">
      <span><Clock3 size={15} aria-hidden="true" /> {day} · {session.start}–{session.end} EAT</span>
      <span><MapPin size={15} aria-hidden="true" /> {session.venue}</span>
    </div>
    <div className="campus-foot">
      <p>{courses[session.code]?.lecturer ?? 'Campus activity'}</p>
      <a href="#timetable" className="desk-link">Class schedule <ArrowRight size={16} aria-hidden="true" /></a>
    </div>
  </article>;
}

export default function Home({ clock, still }) {
  const clockText = `${two(Math.floor(clock.minute / 60))}:${two(clock.minute % 60)}`;
  const scheduled = sessionsFor(clock.day).length;
  const studyBlocks = plan.filter((block) => block.day === clock.day).length;
  return <div className="desk-home">
    <section className="studio-hero" aria-labelledby="page-title">
      <DeskArt variant="horizon" still={still} className="studio-horizon" />
      <div className="studio-veil" aria-hidden="true" />
      <div className="studio-stamp" title="East Africa Time (UTC+3)">
        <span>{clock.label}</span>
        <strong>{clockText} <small>EAT</small></strong>
      </div>
      <div className="studio-copy">
        <p className="studio-kicker"><Sparkles size={15} aria-hidden="true" /> Your study space</p>
        <h1 id="page-title">Karibu, <span>Mwijay.</span></h1>
        <p className="studio-subtitle">Your classes, study plan, and revision notes in one place.</p>
        <div className="studio-actions">
          <a className="button studio-primary" href="#timetable">Open timetable <ArrowRight size={17} aria-hidden="true" /></a>
          <a className="button studio-secondary" href="#materials"><FolderOpen size={17} aria-hidden="true" /> Browse materials</a>
        </div>
      </div>
    </section>

    <section className="desk-daily" aria-labelledby="daily-heading">
      <div className="desk-heading">
        <div>
          <p className="desk-overline">Campus time · {clock.label}</p>
          <h2 id="daily-heading">Today at a glance</h2>
        </div>
        <p className="desk-daily-count"><span>{scheduled} scheduled {scheduled === 1 ? 'session' : 'sessions'}</span><span>{studyBlocks} suggested {studyBlocks === 1 ? 'block' : 'blocks'}</span></p>
      </div>
      <div className="desk-daily-grid">
        <CampusCard clock={clock} />
        <article className="desk-card focus-card">
          <DeskArt variant="grain" still={still} />
          <div className="focus-veil" aria-hidden="true" />
          <div className="desk-card-top">
            <span className="focus-icon"><BookOpen size={20} aria-hidden="true" /></span>
            <span className="desk-overline">Revision pick</span>
            <span className="desk-code">FN200</span>
          </div>
          <h3>Time value of money</h3>
          <p className="focus-copy">Practice for FN200, from simple interest and monthly compounding to annuities.</p>
          <a className="desk-link focus-link" href="#materials/FN200/tvm-questions">Open 35 TVM questions <ArrowUpRight size={16} aria-hidden="true" /></a>
        </article>
      </div>
    </section>

    <section className="desk-shortcuts" aria-labelledby="shortcut-heading">
      <div className="desk-heading">
        <div><p className="desk-overline">{semester.cohort} · {semester.term}</p><h2 id="shortcut-heading">Quick access</h2></div>
      </div>
      <div className="desk-shortcut-grid">
        <a className="shortcut" href="#plan"><span className="square-icon tone-violet"><ListChecks size={19} aria-hidden="true" /></span><span><strong>Study plan</strong><small>{plan.length} weekly study blocks</small></span><ArrowUpRight size={17} aria-hidden="true" /></a>
        <a className="shortcut" href="#materials"><span className="square-icon tone-green"><FolderOpen size={19} aria-hidden="true" /></span><span><strong>Course library</strong><small>{guideCount} bundled guides</small></span><ArrowUpRight size={17} aria-hidden="true" /></a>
        <a className="shortcut" href="#materials/ST119/simplex-activities"><span className="square-icon tone-peach"><Calculator size={19} aria-hidden="true" /></span><span><strong>Simplex activities</strong><small>6 step-by-step solutions</small></span><ArrowUpRight size={17} aria-hidden="true" /></a>
        <a className="shortcut" href={downloads.print} download><span className="square-icon tone-blue"><CalendarDays size={19} aria-hidden="true" /></span><span><strong>Printable timetable</strong><small>Weekly draft · PDF</small></span><ArrowDownToLine size={17} aria-hidden="true" /></a>
      </div>
    </section>
  </div>;
}
