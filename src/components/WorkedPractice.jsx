import { useState } from 'react';
import { ChevronDown, ChevronLeft, ChevronRight, Loader2, Sparkles } from 'lucide-react';
import { Modal } from './ui.jsx';
import { explainWorkedLesson } from '../services/studyAi.js';

function Tableau({ rows, title }) {
  const [cj, labels, ...body] = rows;
  return <div className="workbook-table-scroll" role="region" aria-label={title} tabIndex={0}>
    <table className="workbook-table" aria-label={`${title} values`}>
      <thead>
        <tr className="workbook-cj">{cj.map((value, i) => <td key={i}>{value}</td>)}</tr>
        <tr>{labels.map((label) => <th scope="col" key={label}>{label}</th>)}</tr>
      </thead>
      <tbody>{body.map((row, i) => <tr key={i}>
        {row.map((value, column) => column === 1 ? <th key={column} scope="row">{value}</th> : <td key={column}>{value}</td>)}
      </tr>)}</tbody>
    </table>
  </div>;
}

export default function WorkedPractice({ packId = '', pack, authState, onClose }) {
  const [index, setIndex] = useState(0);
  const [aiLang, setAiLang] = useState('sw');
  const [aiBusy, setAiBusy] = useState(false);
  const [aiError, setAiError] = useState('');
  const [aiExplanation, setAiExplanation] = useState(null);
  const { code, title, source, intro, questions } = pack;
  const item = questions[index];

  function selectQuestion(nextIndex) {
    setIndex(nextIndex);
    setAiExplanation(null);
    setAiError('');
  }

  async function requestAiExplain(lang) {
    setAiLang(lang);
    setAiBusy(true);
    setAiError('');
    try {
      const idToken = authState?.user ? await authState.getIdToken() : '';
      const res = await explainWorkedLesson({
        packId: packId || (code === 'FN200' ? 'tvm-questions' : 'simplex-activities'),
        item,
        source,
        language: lang,
        idToken,
      });
      if (!res?.success) throw new Error(res?.reply || 'AI tutor unavailable right now.');
      setAiExplanation(res);
    } catch (err) {
      setAiError(err?.message || 'Could not reach EC2 n8n AI tutor. Offline steps remain available.');
    } finally {
      setAiBusy(false);
    }
  }

  return <Modal className="workbook-modal" label={`${code} · WORKED PRACTICE`} title={title} onClose={onClose}>
    <p className="guide-source">{source}</p>
    <p className="guide-intro">{intro}</p>
    <div className="workbook-nav">
      <button className="icon-button" type="button" aria-label="Previous question" disabled={index === 0} onClick={() => selectQuestion(index - 1)}><ChevronLeft size={18} /></button>
      <label className="workbook-picker"><span className="sr-only">Choose a question</span>
        <select value={index} onChange={(event) => selectQuestion(Number(event.target.value))}>
          {questions.map(({ number, title }, at) => <option value={at} key={number}>Q{number} · {title}</option>)}
        </select>
      </label>
      <button className="icon-button" type="button" aria-label="Next question" disabled={index === questions.length - 1} onClick={() => selectQuestion(index + 1)}><ChevronRight size={18} /></button>
    </div>
    <article className="workbook-problem" key={item.number}>
      <p className="eyebrow" role="status">Question {item.number} of {questions.length} · {item.topic} · p{item.pages.length > 1 ? 'p' : ''}. {item.pages.join('–')}</p>
      <h3>{item.title}</h3>
      <p className="workbook-text">{item.prompt}</p>
      <div className="vault-actions" style={{ marginBottom: 10 }}>
        <button className="sd-btn-sm primary" type="button" disabled={aiBusy} onClick={() => requestAiExplain('sw')}>
          {aiBusy && aiLang === 'sw' ? <Loader2 size={14} /> : <Sparkles size={14} />}
          <span>{aiBusy && aiLang === 'sw' ? 'Explaining…' : 'AI Explain (Swanglish)'}</span>
        </button>
        <button className="sd-btn-sm" type="button" disabled={aiBusy} onClick={() => requestAiExplain('en')}>
          {aiBusy && aiLang === 'en' ? <Loader2 size={14} /> : <Sparkles size={14} />}
          <span>{aiBusy && aiLang === 'en' ? 'Explaining…' : 'AI Explain (English)'}</span>
        </button>
      </div>
      {aiError && <p className="sd-alert" role="alert">{aiError}</p>}
      {aiExplanation && (
        <section className="worked-ai-box" aria-live="polite">
          <div className="ai-bubble-meta">
            <span>AI TUTOR EXPLANATION · EC2 N8N</span>
            <span>{aiExplanation.model}</span>
          </div>
          <p className="workbook-text"><strong>Concept:</strong> {aiExplanation.concept}</p>
          <ol>
            {(aiExplanation.steps || []).map((step, i) => <li key={i}>{step}</li>)}
          </ol>
          {aiExplanation.check && <p className="workbook-text"><strong>Quick check:</strong> {aiExplanation.check}</p>}
        </section>
      )}
      <details className="workbook-solution">
        <summary><span className="workbook-show">Show worked solution</span><span className="workbook-hide">Hide worked solution</span><ChevronDown size={17} aria-hidden="true" /></summary>
        {item.steps.map(({ title, text, table }) => <section className="workbook-step" key={title}>
          <h4>{title}</h4>
          {table && <Tableau rows={table} title={title} />}
          <p className="workbook-text">{text}</p>
        </section>)}
        <div className="workbook-answer"><strong>Answer check</strong><p className="workbook-text">{item.answer}</p></div>
      </details>
    </article>
  </Modal>;
}
