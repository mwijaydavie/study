import { useState } from 'react';
import { ChevronDown, ChevronLeft, ChevronRight } from 'lucide-react';
import { Modal } from './ui.jsx';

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

export default function WorkedPractice({ pack, onClose }) {
  const [index, setIndex] = useState(0);
  const { code, title, source, intro, questions } = pack;
  const item = questions[index];
  return <Modal className="workbook-modal" label={`${code} · WORKED PRACTICE`} title={title} onClose={onClose}>
    <p className="guide-source">{source}</p>
    <p className="guide-intro">{intro}</p>
    <div className="workbook-nav">
      <button className="icon-button" type="button" aria-label="Previous question" disabled={index === 0} onClick={() => setIndex(index - 1)}><ChevronLeft size={18} /></button>
      <label className="workbook-picker"><span className="sr-only">Choose a question</span>
        <select value={index} onChange={(event) => setIndex(Number(event.target.value))}>
          {questions.map(({ number, title }, at) => <option value={at} key={number}>Q{number} · {title}</option>)}
        </select>
      </label>
      <button className="icon-button" type="button" aria-label="Next question" disabled={index === questions.length - 1} onClick={() => setIndex(index + 1)}><ChevronRight size={18} /></button>
    </div>
    <article className="workbook-problem" key={item.number}>
      <p className="eyebrow" role="status">Question {item.number} of {questions.length} · {item.topic} · p{item.pages.length > 1 ? 'p' : ''}. {item.pages.join('–')}</p>
      <h3>{item.title}</h3>
      <p className="workbook-text">{item.prompt}</p>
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
