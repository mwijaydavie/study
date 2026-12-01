import { useEffect, useLayoutEffect, useState } from 'react';

const themeKey = 'studydesk:appearance:v1';
const themes = ['dark', 'light', 'system'];

export function useMedia(query) {
  const [matches, setMatches] = useState(() => window.matchMedia(query).matches);
  useEffect(() => {
    const media = window.matchMedia(query);
    const sync = () => setMatches(media.matches);
    sync();
    media.addEventListener('change', sync);
    return () => media.removeEventListener('change', sync);
  }, [query]);
  return matches;
}

function readTheme() {
  try {
    const saved = localStorage.getItem(themeKey);
    if (themes.includes(saved)) return saved;
  } catch { /* The installed app still works when storage is blocked. */ }
  return 'light';
}

export function useAppearance() {
  const [appearance, setAppearance] = useState(readTheme);
  const systemDark = useMedia('(prefers-color-scheme: dark)');
  const theme = appearance === 'system' ? (systemDark ? 'dark' : 'light') : appearance;
  useLayoutEffect(() => {
    document.documentElement.dataset.theme = theme;
    document.querySelector('meta[name="theme-color"]')?.setAttribute('content', theme === 'dark' ? '#0c1930' : '#f2f7ff');
  }, [theme]);
  function choose(next) {
    if (!themes.includes(next)) return;
    setAppearance(next);
    try { localStorage.setItem(themeKey, next); } catch { /* Keep the choice for this visit. */ }
  }
  return { appearance, theme, choose };
}
