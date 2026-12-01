// Effects are decorative. A missing GPU, restrictive iframe, or old observer
// API should leave the CSS/static art in place rather than block StudyDesk.
export function createEffectContext(canvas, attributes) {
  if (!canvas || typeof ResizeObserver !== 'function' || typeof IntersectionObserver !== 'function') return null;
  try {
    return canvas.getContext('webgl2', { ...attributes, powerPreference: 'low-power' });
  } catch {
    return null;
  }
}
