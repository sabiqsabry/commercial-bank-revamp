import { AnimatePresence, motion } from 'motion/react';
import { useEffect, useState } from 'react';
import { CreditCard, Pause, Play, Receipt, Wallet } from 'lucide-react';
import logo from '../../assets/logo.svg';
import { useCalm } from '../../app/prefs';
import { DrawnIcon, shieldPaths } from '../../design/anim';
import { ease } from '../../design/motion';
import { Button } from '../../design/ui';

/** B-C7: preview cards blur in, about a quarter of a second apart. */
function PreviewCards() {
  const calm = useCalm();
  const cards = [
    { icon: Wallet, title: 'Everyday Savings', sub: 'Balance at a glance' },
    { icon: Receipt, title: 'Home power', sub: 'Due in 3 days' },
    { icon: CreditCard, title: 'Debit Platinum', sub: 'Freeze any time' },
  ];
  return (
    <div className="art art-cards">
      {cards.map((c, i) => (
        <motion.div
          key={c.title}
          className="art-card"
          initial={calm ? { opacity: 0 } : { opacity: 0, scale: 0.8, filter: 'blur(8px)' }}
          animate={{ opacity: 1, scale: 1, filter: 'blur(0px)' }}
          transition={calm ? { duration: 0.15 } : { delay: 0.1 + i * 0.265, opacity: { duration: 0.45, delay: 0.1 + i * 0.265 }, duration: 1.1 }}
        >
          <c.icon size={22} />
          <span><strong>{c.title}</strong><small>{c.sub}</small></span>
        </motion.div>
      ))}
    </div>
  );
}

/** A7: bars retarget every 2 s. */
function Bars() {
  const calm = useCalm();
  const sets = [[40, 70, 55, 90, 65], [70, 50, 85, 60, 95]] as const;
  const [beat, setBeat] = useState(0);
  useEffect(() => {
    if (calm) return;
    const t = setInterval(() => setBeat((b) => b + 1), 2000);
    return () => clearInterval(t);
  }, [calm]);
  return (
    <div className="art art-bars">
      {sets[beat % 2]!.map((h, i) => (
        <motion.span key={i} initial={{ height: '10%' }} animate={{ height: `${h}%` }} transition={{ duration: calm ? 0 : 0.88, ease: [0.39, 0.23, 0, 0.95] }} />
      ))}
    </div>
  );
}

const slides = [
  { title: 'See where you stand', body: 'Balances, upcoming bills and recent activity on one screen.', Art: PreviewCards },
  { title: 'Know the fee before you pay', body: 'Every transfer shows its rail, fee and arrival time before you approve it.', Art: Bars },
  { title: 'Stay in control', body: 'Freeze a card, set limits and remove devices yourself.', Art: () => <div className="art"><DrawnIcon paths={shieldPaths} /></div> },
];

/** A6: 485 ms page slide with a stepped bar. Autoplay is slow, pausable, and off for reduced motion. */
export function Onboarding({ onDone }: { onDone: () => void }) {
  const calm = useCalm();
  const [index, setIndex] = useState(0);
  const [paused, setPaused] = useState(false);
  const [held, setHeld] = useState(false);
  const last = index === slides.length - 1;
  const playing = !calm && !paused && !held && !last;

  useEffect(() => {
    if (!playing) return;
    const t = setTimeout(() => setIndex((i) => i + 1), 6000);
    return () => clearTimeout(t);
  }, [playing, index]);

  const go = (i: number) => setIndex(Math.max(0, Math.min(slides.length - 1, i)));

  return (
    <main className="onboarding" aria-labelledby="tour-title">
      <header>
        <img src={logo} alt="Commercial Bank" width="150" height="45" />
        <Button variant="ghost" onClick={onDone}>Skip tour</Button>
      </header>
      <h1 id="tour-title" className="sr-only">A quick tour</h1>
      <div className="step-bar" role="progressbar" aria-label="Tour progress" aria-valuemin={1} aria-valuemax={slides.length} aria-valuenow={index + 1}>
        <motion.span animate={{ scaleX: (index + 1) / slides.length }} transition={{ duration: calm ? 0 : 0.485, ease: ease.page }} />
      </div>
      <div
        className="slides"
        onPointerEnter={(e) => e.pointerType === 'mouse' && setHeld(true)}
        onPointerLeave={() => setHeld(false)}
        onPointerDown={() => setPaused(true)}
        onFocus={() => setHeld(true)}
        onBlur={() => setHeld(false)}
      >
        <motion.div className="slide-track" initial={false} animate={{ x: `${-index * 100}%` }} transition={{ duration: calm ? 0 : 0.485, ease: ease.page }}>
          {/* The drag rests at zero here; the track outside it holds the slide position. */}
          <motion.div
            className="slide-drag"
            drag={calm ? false : 'x'}
            dragConstraints={{ left: 0, right: 0 }}
            dragDirectionLock
            onDragEnd={(_, info) => Math.abs(info.offset.x) > 60 && go(index + (info.offset.x < 0 ? 1 : -1))}
          >
            {slides.map(({ title, body, Art }, i) => (
              <section className="slide" key={title} aria-hidden={i !== index} inert={i !== index}>
                {i === index ? <Art /> : <div className="art" />}
                <h2>{title}</h2>
                <p className="muted">{body}</p>
              </section>
            ))}
          </motion.div>
        </motion.div>
      </div>
      <div className="tour-actions">
        {!calm && !last && (
          <Button variant="ghost" icon={paused ? Play : Pause} onClick={() => setPaused(!paused)}>
            {paused ? 'Play' : 'Pause'}
          </Button>
        )}
        {index > 0 && <Button onClick={() => go(index - 1)}>Back</Button>}
        <AnimatePresence mode="popLayout" initial={false}>
          <motion.div key={last ? 'start' : 'next'} initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }} transition={{ duration: 0.48 }}>
            <Button variant="primary" onClick={last ? onDone : () => go(index + 1)}>
              {last ? 'Sign in' : 'Next'}
            </Button>
          </motion.div>
        </AnimatePresence>
      </div>
      <p className="muted small center">Unofficial redesign concept · demo data</p>
    </main>
  );
}
