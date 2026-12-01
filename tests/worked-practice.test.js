import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import practice from '../src/data/worked-practice.json' with { type: 'json' };

const read = (path) => readFileSync(new URL(`../${path}`, import.meta.url), 'utf8');

test('Flutter and web use byte-identical worked practice', () => {
  assert.equal(read('src/data/worked-practice.json'), read('mobile/assets/data/worked-practice.json'));
});

test('all 35 TVM exercises carry the matching pages, calculations, and timing assumptions', () => {
  const { source, questions } = practice['tvm-questions'];
  assert.equal(source, 'TVM_QUESTIONS[1].pdf');
  assert.equal(questions.length, 35);
  for (const [index, q] of questions.entries()) {
    assert.equal(q.number, index + 1);
    assert.ok(q.pages.length && q.pages.every((n) => n >= 1 && n < 6));
    assert.ok(q.prompt.length > 50 && q.steps.length >= 2 && q.answer);
  }
  assert.match(questions[0].answer, /1,200,000\.00[^]*6,200,000\.00/);
  assert.match(questions[12].steps[0].text, /0\.0125 per period[^]*24 periods/);
  assert.match(questions[12].answer, /16,168,212\.60/);
  assert.match(questions[21].steps[0].text, /Assume end-of-year/);
  assert.match(questions[33].steps[0].text, /ordinary annuity/);
  assert.match(questions[34].steps[0].text, /Assume annual compounding/);
});

test('six activities show slack, every tableau, a genuine optimum, and the Q2 alternate', () => {
  const { source, questions } = practice['simplex-activities'];
  assert.equal(source, 'STUDENT ACTIVITIES-BBIT2.pdf');
  assert.equal(questions.length, 6);
  for (const [index, q] of questions.entries()) {
    assert.equal(q.number, index + 1);
    assert.ok(q.pages.length && q.pages.every((n) => n >= 1 && n <= 4));
    assert.match(q.steps[1].text, /Slack = limit − amount used/);
    const tableaux = q.steps.filter((step) => step.table);
    const fixed = tableaux[0].table[0];
    assert.equal(tableaux.length, [3, 2, 3, 3, 4, 4][index]);
    for (const { table } of tableaux) {
      assert.equal(table[0][1], 'Cj');
      assert.deepEqual(table[0], fixed);
      assert.deepEqual(table[1].slice(0, 2), ['Cb', 'BV']);
      assert.deepEqual(table[1].slice(-2), ['RHS', 'Ratio']);
      assert.deepEqual(table.slice(-2).map((row) => row[1]), ['Zj', 'Cj−Zj']);
      assert.ok(table.every((row) => row.length === fixed.length));
    }
    const finalScores = tableaux.at(-1).table.at(-1).slice(2, -2);
    assert.ok(finalScores.every((s) => s === '0' || s.startsWith('-')));
    assert.match(q.answer, new RegExp(`Maximum profit: Sh ${['520', '1440', '420', '62', '8450/3', '2825'][index]}$`));
  }
  assert.match(questions[1].steps.at(-1).text, /Alternate optimum: x₁ = 8, x₂ = 6/);
});

test('both Android cold-launch paths use the cool mark instead of a yellow tick or launcher icon', () => {
  const base = 'mobile/android/app/src/main/res';
  assert.match(read(`${base}/values-v31/styles.xml`), /windowSplashScreenAnimatedIcon">@drawable\/studydesk_launch_mark/);
  assert.match(read(`${base}/drawable/launch_background.xml`), /@drawable\/studydesk_launch_mark/);
  assert.doesNotMatch(read(`${base}/drawable/studydesk_launch_mark.xml`), /checkmark|launch_accent/);
  assert.doesNotMatch(read(`${base}/drawable/launch_background.xml`), /ic_launcher/);
});
