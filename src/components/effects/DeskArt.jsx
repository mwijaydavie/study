import { Component, lazy, Suspense, useEffect, useRef, useState } from 'react';

const GradientASCII = lazy(() => import('./GradientASCII.jsx'));
const Grainient = lazy(() => import('./Grainient.jsx'));
const sky = ['#203eac', '#758cdb', '#a9cbff', '#e3efff'];
const ember = ['#1b1622', '#332130', '#724450', '#bc7759', '#f5ba7b'];

class ArtBoundary extends Component {
  state = { failed: false };
  static getDerivedStateFromError() { return { failed: true }; }
  render() { return this.state.failed ? null : this.props.children; }
}

export default function DeskArt({ variant, still = false, className = '' }) {
  const art = useRef(null);
  const horizon = variant === 'horizon';
  const [nearViewport, setNearViewport] = useState(horizon);
  useEffect(() => {
    // Don't compile the second shader until the revision card is approached.
    if (still || nearViewport || typeof IntersectionObserver !== 'function') return;
    const observer = new IntersectionObserver((entries) => {
      if (entries.some((entry) => entry.isIntersecting)) setNearViewport(true);
    }, { rootMargin: '24px' });
    observer.observe(art.current);
    return () => observer.disconnect();
  }, [nearViewport, still]);
  return <div ref={art} className={`desk-art desk-art--${variant} ${className}`} aria-hidden="true">
    <img className="desk-art-still" src={horizon ? '/art/desk-horizon.webp' : '/art/desk-grain.webp'} alt="" />
    {!still && nearViewport && <ArtBoundary><Suspense fallback={null}>
      {horizon ? <GradientASCII
        className="desk-art-live" colors={sky} shape="horizon" characters=" .:-+=xX0S8#@"
        cellSize={18} density={0.87} glyphOpacity={0.87} gradientOpacity={0.86}
        glow={0.19} depthOfField={0.07} softness={0.58} flow={0.59} flicker={0.11}
        speed={0.45} scale={1.13} grain={0.064} variation={1.7} dpr={1.2}
        intro={false} clickEffect="none" /> : <Grainient
        className="desk-art-live" colors={ember} angle={53} flow={1.18} scale={1.3}
        softness={0.84} speed={0.44} silk={0.54} grainAmount={0.074} grainSize={1.5}
        grainAnimated={false} interactive={false} clickSwirl={false} intro={false} dpr={1} />}
    </Suspense></ArtBoundary>}
  </div>;
}
