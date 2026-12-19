/** B-D2: an account row grows into the account header, and shrinks back, where the browser can do it. */
import { useLayoutEffect, type MouseEvent } from 'react';
import { useNavigate } from 'react-router';
import { useCalm } from '../../app/prefs';
import { preloadPath } from '../../app/pages';

/** Longest the tap waits for the destination before navigating without the effect. */
const BUDGET_MS = 100;
let arrived: (() => void) | null = null;

/** The destination calls this; a pending transition is captured once its layout exists. */
export function useArrived() {
  useLayoutEffect(() => {
    arrived?.();
  });
}

const within = (ms: number, work: Promise<void>) =>
  Promise.race([work.then(() => true, () => false), new Promise<boolean>((r) => setTimeout(r, ms, false))]);

/**
 * `to` is the destination. Going back, `back` is the id of the account whose row the header shrinks into;
 * going forward the clicked element's closest `[data-account]` is what grows.
 */
export function useExpand() {
  const navigate = useNavigate();
  const calm = useCalm();
  return (e: MouseEvent<HTMLElement>, to: string, back?: string) => {
    if (calm || !document.startViewTransition || e.button !== 0 || e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return;
    e.preventDefault();
    const source = back ? null : e.currentTarget.closest<HTMLElement>('[data-account]');
    void (async () => {
      if (!(await within(BUDGET_MS, preloadPath(to)))) return void navigate(to);
      if (source) source.style.viewTransitionName = 'account-hero';
      let target: HTMLElement | null = null;
      const transition = document.startViewTransition(async () => {
        const mounted = new Promise<void>((done) => (arrived = done));
        void navigate(to);
        if (!(await within(BUDGET_MS, mounted))) transition.skipTransition();
        arrived = null;
        if (source) source.style.viewTransitionName = '';
        if (back) {
          target = document.querySelector<HTMLElement>(`main [data-account="${back}"]`);
          if (target) target.style.viewTransitionName = 'account-hero';
        }
      });
      const clear = () => {
        if (source) source.style.viewTransitionName = '';
        if (target) target.style.viewTransitionName = '';
      };
      transition.finished.then(clear, clear);
    })();
  };
}
