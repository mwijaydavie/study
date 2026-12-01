import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const read = (path) => readFileSync(new URL(`../${path}`, import.meta.url), 'utf8');
function rgb(color) {
  const hex = color.length < 5 ? [...color.slice(0, 3)].map((n) => n.repeat(2)).join('') : color.slice(0, 6);
  return hex.match(/../g).map((n) => Number.parseInt(n, 16));
}
function luminance(color) {
  const [r, g, b] = rgb(color).map((channel) => {
    const s = channel / 255;
    return s <= .04045 ? s / 12.92 : ((s + .055) / 1.055) ** 2.4;
  });
  return .2126 * r + .7152 * g + .0722 * b;
}
function contrast(a, b) {
  const [dark, light] = [a, b].map(luminance).sort((x, y) => x - y);
  return (light + .05) / (dark + .05);
}

const webStyle = read('src/styles.css');
const getProps = (text) => Object.fromEntries([...text.matchAll(/--([a-z-]+):\s*#([0-9a-f]+);/g)].map(([,key, color]) => [key, color]));

test('blue web chrome matches the pre-paint page, installed app and native canvas', () => {
  const [night, day] = webStyle.split(":root[data-theme='light']").map(getProps);
  const html = read('index.html');
  const hook = read('src/hooks/useAppearance.js');
  const mobilePalette = read('mobile/lib/app/theme/personal_blue_theme.dart');
  const manifest = JSON.parse(read('public/manifest.webmanifest'));
  assert.equal(manifest.theme_color, `#${day.paper}`);
  assert.equal(manifest.background_color, '#12264d');
  for (const [mode, props, native] of [['dark', night, 'nightCanvas'], ['light', day, 'lightCanvas']]) {
    assert.ok(html.includes(`#${props.paper}`) && hook.includes(`#${props.paper}`), mode);
    assert.ok(mobilePalette.includes(`${native} = Color(0xff${props.paper})`), mode);
    for (const [text, bg] of [['ink', 'paper'], ['muted', 'surface-inset'], ['accent-ink', 'accent-soft'], ['status-ink', 'status-soft'], ['strong-ink', 'strong-button'], ['strong-ink', 'strong-hover']]) {
      assert.ok(contrast(props[text], props[bg]) >= 4.5, `${mode} ${text} against ${bg}`);
    }
  }
});

test('decorative gradients, focus indicators and live artwork are blue, not warm accents', () => {
  for (const filename of ['src/styles.css', 'src/studio.css', 'src/worked-practice.css', 'src/components/effects/DeskArt.jsx', 'public/icons/favicon.svg']) {
    for (const [,hex] of read(filename).matchAll(/#([0-9a-f]{3,8})\b/g)) {
      const [r, g, b] = rgb(hex);
      assert.ok(r <= g && g <= b, `${filename}: #${hex} is not blue or neutral`);
    }
  }
});
