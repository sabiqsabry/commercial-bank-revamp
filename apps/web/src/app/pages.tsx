/**
 * Route-level code splitting. The shell, sign-in and Home stay in the first download; every other page
 * is fetched when first needed. A loaded chunk renders synchronously, so no fallback flashes and a
 * view transition can capture the real destination.
 */
import { Component, type ComponentType, type ReactNode } from 'react';
import { Button, Notice, PageHead, Panel } from '../design/ui';

const chunks: { retry: () => void }[] = [];

function chunk<M>(load: () => Promise<M>) {
  let loaded: M | undefined;
  let pending: Promise<M> | undefined;
  let failed = false;
  let error: unknown;
  const current = () =>
    (pending ??= load().then(
      (m) => (loaded = m),
      (e: unknown) => {
        failed = true;
        error = e;
        throw e;
      },
    ));
  const retry = () => {
    if (failed) pending = undefined;
    failed = false;
  };
  chunks.push({ retry });
  return {
    preload: () => {
      retry();
      return current().then(() => undefined);
    },
    page<P extends object>(pick: (m: M) => ComponentType<P>) {
      return function LazyPage(props: P) {
        // Suspend by throwing, not with use(): once loaded, the retried render would skip the hook.
        if (!loaded) throw failed ? error : current();
        const Page = pick(loaded) as ComponentType<object>;
        return <Page {...props} />;
      };
    },
  };
}

const accounts = chunk(() => import('../features/accounts/Accounts'));
const transfer = chunk(() => import('../features/pay/Transfer'));
const payments = chunk(() => import('../features/pay/Payments'));
const payPages = chunk(() => import('../features/pay/PayPages'));
const cards = chunk(() => import('../features/cards/Cards'));
const deposits = chunk(() => import('../features/deposits/Deposits'));
const insights = chunk(() => import('../features/insights/Insights'));
const notifications = chunk(() => import('../features/notifications/Notifications'));
const settings = chunk(() => import('../features/settings/Settings'));

export const Accounts = accounts.page((m) => m.Accounts);
export const AccountDetail = accounts.page((m) => m.AccountDetail);
export const Transfer = transfer.page((m) => m.Transfer);
export const BillPay = payments.page((m) => m.BillPay);
export const QrPay = payments.page((m) => m.QrPay);
export const CardPay = payments.page((m) => m.CardPay);
export const PayHub = payPages.page((m) => m.PayHub);
export const Payees = payPages.page((m) => m.Payees);
export const ScheduledPayments = payPages.page((m) => m.ScheduledPayments);
export const Cards = cards.page((m) => m.Cards);
export const Deposits = deposits.page((m) => m.Deposits);
export const OpenDeposit = deposits.page((m) => m.OpenDeposit);
export const LoanDetail = deposits.page((m) => m.LoanDetail);
export const Insights = insights.page((m) => m.Insights);
export const Notifications = notifications.page((m) => m.Notifications);
export const SettingsPage = settings.page((m) => m.SettingsPage);

const routes: [RegExp, ReturnType<typeof chunk>][] = [
  [/^\/accounts/, accounts],
  [/^\/pay\/(own|combank|other)/, transfer],
  [/^\/pay\/(bill|qr|card)/, payments],
  [/^\/pay/, payPages],
  [/^\/cards/, cards],
  [/^\/(deposits|loans)/, deposits],
  [/^\/insights/, insights],
  [/^\/notifications/, notifications],
  [/^\/settings/, settings],
];

/** Fetches the chunk for a path ahead of the navigation. A failure is reported when the page renders. */
export function preloadPath(path: string): Promise<void> {
  const match = routes.find(([re]) => re.test(path));
  return match ? match[1].preload() : Promise.resolve();
}

/** Fetches ahead on press or keyboard focus of a link, and everything else once the browser is idle. */
export function startPreloading(): () => void {
  const intent = (e: Event) => {
    const a = (e.target as Element).closest?.('a[href]');
    if (a) preloadPath(new URL((a as HTMLAnchorElement).href).pathname).catch(() => {});
  };
  document.addEventListener('pointerdown', intent, { passive: true });
  document.addEventListener('focusin', intent);
  const all = () => routes.forEach(([, c]) => c.preload().catch(() => {}));
  // Safari has no requestIdleCallback.
  const idle = 'requestIdleCallback' in window;
  const handle = idle ? requestIdleCallback(all, { timeout: 4000 }) : window.setTimeout(all, 1500);
  return () => {
    document.removeEventListener('pointerdown', intent);
    document.removeEventListener('focusin', intent);
    if (idle) cancelIdleCallback(handle);
    else clearTimeout(handle);
  };
}

/** Keeps the shell usable when a page cannot be fetched. Leaving the page clears the error. */
export class PageBoundary extends Component<{ resetKey: string; children: ReactNode }, { failed: boolean }> {
  state = { failed: false };
  static getDerivedStateFromError() {
    return { failed: true };
  }
  componentDidUpdate(previous: { resetKey: string }) {
    if (previous.resetKey !== this.props.resetKey && this.state.failed) this.retry();
  }
  retry = () => {
    chunks.forEach((c) => c.retry());
    this.setState({ failed: false });
  };
  render() {
    if (!this.state.failed) return this.props.children;
    return (
      <>
        <PageHead title="This page did not load" />
        <Panel>
          <Notice tone="error">Check your connection, then try again. If you were making a payment, check your history before sending it again.</Notice>
          <div className="actions">
            <Button variant="primary" onClick={this.retry}>Try again</Button>
            <Button onClick={() => location.reload()}>Reload the portal</Button>
          </div>
          <p className="muted small">Reloading resets the demo balances and history.</p>
        </Panel>
      </>
    );
  }
}
