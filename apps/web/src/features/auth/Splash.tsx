import { motion } from 'motion/react';
import { useEffect, useState } from 'react';
import logo from '../../assets/logo.svg';
import { useCalm } from '../../app/prefs';
import { ease } from '../../design/motion';

/** A5: first visit in a session only; any key or click skips it. */
export function Splash({ onDone }: { onDone: () => void }) {
  const calm = useCalm();
  useEffect(() => {
    const t = setTimeout(onDone, calm ? 600 : 1700);
    window.addEventListener('keydown', onDone);
    return () => {
      clearTimeout(t);
      window.removeEventListener('keydown', onDone);
    };
  }, [calm, onDone]);

  return (
    <motion.div className="splash" onClick={onDone} exit={{ opacity: 0, transition: { duration: 0.2, ease: 'linear' } }}>
      <motion.img
        src={logo}
        alt="Commercial Bank"
        width="240"
        height="72"
        initial={{ opacity: 0, scale: calm ? 1 : 0.25 }}
        animate={{ opacity: 1, scale: 1 }}
        transition={{ duration: 0.4, ease: 'easeOut' }}
      />
      <p className="muted">Unofficial redesign concept</p>
      {!calm && (
        <>
          {/* rise, rise again and leave over the logo */}
          <motion.span
            className="splash-capsule"
            aria-hidden="true"
            initial={{ y: '100vh' }}
            animate={{ y: ['100vh', '62vh', '-4vh'] }}
            transition={{ delay: 0.35, duration: 0.715, times: [0, 0.56, 1], ease: [ease.splashRise1, ease.splashRise2] }}
          />
          {/* the column widens to full screen */}
          <motion.span
            className="splash-widen"
            aria-hidden="true"
            initial={{ clipPath: 'inset(0 calc(50% - 52px) 0 calc(50% - 52px) round 52px)', opacity: 0 }}
            animate={{ clipPath: 'inset(0 0% 0 0% round 0px)', opacity: 1 }}
            transition={{ delay: 1.06, duration: 0.405, ease: ease.splashWiden, opacity: { delay: 1.06, duration: 0.01 } }}
          />
        </>
      )}
    </motion.div>
  );
}

/** B-B1: brief logo zoom as the portal appears. Under 500 ms and never blocks a click. */
export function PostSignIn() {
  const calm = useCalm();
  const [done, setDone] = useState(false);
  if (calm || done) return null;
  return (
    <motion.div
      className="post-sign-in"
      aria-hidden="true"
      initial={{ opacity: 1 }}
      animate={{ opacity: 0 }}
      transition={{ delay: 0.23, duration: 0.17, ease: 'linear' }}
      onAnimationComplete={() => setDone(true)}
    >
      <motion.img src={logo} alt="" width="240" height="72" initial={{ scale: 1 }} animate={{ scale: 8 }} transition={{ duration: 0.4, ease: [0.55, 0, 1, 0.45] }} />
    </motion.div>
  );
}
