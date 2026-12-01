import { Component, lazy, Suspense, useEffect, useRef, useState } from 'react';

const GradientASCII = lazy(() => import('./GradientASCII.jsx'));
const Grainient = lazy(() => import('./Grainient.jsx'));
const sky = ['#203eac', '#758cdb', '#a9cbff', '#e3efff'];
const launchSky = ['#223e97', '#587bea', '#91b6ff', '#e3f2ff'];
const blueGrain = ['#10213e', '#1b3b68', '#2c59a0', '#4f8cd9', '#93cfff'];

class ArtBoundary extends Component {
  state = { failed: false };
  static getDerivedStateFromError() { return { failed: true }; }
  render() { return this.state.failed ? null : this.props.children; }
}

export default function DeskArt({ variant, still = false, className = '' }) {
  const art = useRef(null);
  const launch = variant === 'launch';
  const horizon = variant === 'horizon' || launch;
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
    <img className="desk-art-still" src={horizon ? '/art/desk-horizon.webp' : '/art/desk-grain.webp'} fetchPriority={launch ? 'high' : undefined} alt="" />
    {!still && nearViewport && <ArtBoundary><Suspense fallback={null}>
      {horizon ? <GradientASCII
        className="desk-art-live" colors={launch ? launchSky : sky} shape="horizon" characters=" =+xX0S8#@"
        cellSize={18} density={launch ? 0.8 : 0.87} glyphOpacity={0.87} gradientOpacity={launch ? 0.93 : 0.86}
        glow={launch ? 0 : 0.19} depthOfField={launch ? 0 : 0.07} softness={0.58} flow={0.59} flicker={launch ? 0.035 : 0.11}
        speed={launch ? 0.32 : 0.45} scale={1.13} grain={0.064} variation={1.7} dpr={launch ? 1 : 1.2}
        intro={false} mouseInteraction={!launch} clickEffect="none" /> : <Grainient
        className="desk-art-live" colors={blueGrain} angle={53} flow={1.18} scale={1.3}
        softness={0.84} speed={0.44} silk={0.54} grainAmount={0.074} grainSize={1.5}
        grainAnimated={false} interactive={false} clickSwirl={false} intro={false} dpr={1} />}
    </Suspense></ArtBoundary>}
  </div>;
}
