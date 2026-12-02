import { useState } from 'react';
import { BookOpenCheck, CheckCircle2, Sparkles } from 'lucide-react';
import { Modal } from './ui.jsx';

export function StudyKitViewer({ kit }) {
  const [answers, setAnswers] = useState({});
  const quiz = Array.isArray(kit?.quiz) ? kit.quiz : [];
  const points = Array.isArray(kit?.keyPoints) ? kit.keyPoints : [];
  const answeredCount = Object.keys(answers).length;
  const correctCount = quiz.reduce((acc, q, i) => (answers[i] === q.answerIndex ? acc + 1 : acc), 0);

  return (
    <div className="kit-stack">
      {kit?.summary && (
        <section className="kit-section">
          <h3><Sparkles size={16} aria-hidden="true" /> Summary</h3>
          <p className="ai-bubble-text">{kit.summary}</p>
        </section>
      )}
      {points.length > 0 && (
        <section className="kit-section">
          <h3><BookOpenCheck size={16} aria-hidden="true" /> Key Exam Points</h3>
          <ul className="kit-points">
            {points.map((pt, i) => <li key={i}>{pt}</li>)}
          </ul>
        </section>
      )}
      {quiz.length > 0 && (
        <section className="kit-section">
          <div className="vault-header">
            <h3><CheckCircle2 size={16} aria-hidden="true" /> Practice Quiz ({quiz.length} questions)</h3>
            {answeredCount > 0 && <span className="vault-badge">Score: {correctCount}/{answeredCount}</span>}
          </div>
          {quiz.map((q, qIdx) => {
            const picked = answers[qIdx];
            const revealed = picked !== undefined;
            return (
              <div className="quiz-card" key={qIdx}>
                <strong>Q{qIdx + 1}. {q.question}</strong>
                <div className="quiz-options">
                  {(q.options || []).map((opt, optIdx) => {
                    let state;
                    if (revealed) {
                      if (optIdx === q.answerIndex) state = 'correct';
                      else if (optIdx === picked) state = 'wrong';
                    }
                    return (
                      <button
                        key={optIdx}
                        type="button"
                        className="quiz-opt"
                        data-state={state}
                        onClick={() => setAnswers((prev) => ({ ...prev, [qIdx]: optIdx }))}
                      >
                        {String.fromCharCode(65 + optIdx)}. {opt}
                      </button>
                    );
                  })}
                </div>
                {revealed && (
                  <p className="quiz-explain">
                    <strong>{picked === q.answerIndex ? 'Correct.' : `Answer: ${String.fromCharCode(65 + q.answerIndex)}.`}</strong> {q.explanation}
                  </p>
                )}
              </div>
            );
          })}
        </section>
      )}
    </div>
  );
}

export default function AiKitModal({ title, subtitle, kit, onClose }) {
  return (
    <Modal label="AI STUDY KIT · EC2 N8N" title={title || 'AI Document Analysis'} onClose={onClose}>
      {subtitle && <p className="guide-source">{subtitle}</p>}
      <StudyKitViewer kit={kit} />
    </Modal>
  );
}
