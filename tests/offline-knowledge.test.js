import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import guides from '../src/data/guides.json' with { type: 'json' };
import bank from '../src/data/study-quiz.json' with { type: 'json' };

const read = (path) => readFileSync(new URL(`../${path}`, import.meta.url), 'utf8');

test('each quiz source has a guide, at least five unique questions and valid page citations', () => {
  assert.equal(new Set(bank.questions.map(({ id }) => id)).size, bank.questions.length);
  const sources = new Map(bank.sources.map((source) => [source.id, source]));
  for (const guide of Object.values(guides)) {
    if (guide.quizSource) assert.ok(sources.has(guide.quizSource));
  }
  for (const source of sources.values()) {
    const guide = Object.values(guides).find((entry) => entry.quizSource === source.id);
    assert.ok(guide?.source.startsWith(source.file.split(' · ')[0]));
    assert.ok(bank.questions.filter((q) => q.source === source.id).length >= 5);
  }
  for (const { source, pages, answer, choices, explanation } of bank.questions) {
    assert.ok(sources.has(source));
    assert.ok(pages.length && pages.every((p) => Number.isInteger(p) && p >= 1 && p <= sources.get(source).pageCount));
    assert.ok(Number.isInteger(answer) && answer >= 0 && answer < choices.length);
    assert.equal(new Set(choices).size, choices.length);
    assert.ok(explanation.trim());
  }
});

test('Android launch themes reference neutral system light/night colors that match Flutter', () => {
  const base = 'mobile/android/app/src/main/res';
  for (const [dir, dartFile, swatch] of [
    ['values', 'mobile/lib/design.dart', 'launchSurface'],
    ['values-night', 'mobile/lib/app/theme/personal_yellow_theme.dart', 'nightCanvas'],
  ]) {
    const color = read(`${base}/${dir}/colors.xml`).match(/name="studydesk_launch_surface">#([0-9A-F]{6})</i)[1];
    assert.match(read(dartFile), new RegExp(`${swatch} = Color\\(0xff${color}\\)`, 'i'));
  }
  assert.match(read(`${base}/values-v31/styles.xml`), /windowSplashScreenBackground">@color\/studydesk_launch_surface</);
  assert.match(read(`${base}/drawable/launch_background.xml`), /@color\/studydesk_launch_surface/);
});

test('original class PDFs are not in the bundled Flutter assets', () => {
  const yaml = read('mobile/pubspec.yaml');
  const pdfs = [...yaml.matchAll(/^\s+- ([^\n]+\.pdf)\s*$/gm)].map((match) => match[1]);
  assert.deepEqual(pdfs, ['assets/downloads/bit-year-2-timetable.pdf']);
  assert.ok(!yaml.includes('study-materials/'));
});
