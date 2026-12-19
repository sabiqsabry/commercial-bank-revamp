import { MotionConfig } from 'motion/react';
import { Suspense, useEffect } from 'react';
import { Link, Route, Routes, useLocation } from 'react-router';
import { SignIn } from '../features/auth/SignIn';
import { Home } from '../features/home/Home';
import { Empty, PageHead, Panel, Skeleton } from '../design/ui';
import { PostSignIn } from '../features/auth/Splash';
import {
  AccountDetail, Accounts, BillPay, CardPay, Cards, Deposits, Insights, LoanDetail, Notifications, OpenDeposit,
  PageBoundary, Payees, PayHub, QrPay, ScheduledPayments, SettingsPage, startPreloading, Transfer,
} from './pages';
import { usePrefs } from './prefs';
import { useSession } from './session';
import { Shell } from './Shell';

function NotFound() {
  return (
    <>
      <PageHead title="Page not found" />
      <Empty title="There is nothing at this address">
        <Link to="/">Go to Home</Link>
      </Empty>
    </>
  );
}

export function App() {
  const { signedIn, fresh } = useSession();
  const { prefs } = usePrefs();
  const { pathname } = useLocation();
  useEffect(() => (signedIn ? startPreloading() : undefined), [signedIn]);
  return (
    <MotionConfig reducedMotion={prefs.simple ? 'always' : 'user'}>
      {!signedIn ? (
        <SignIn />
      ) : (
        <Shell>
          {fresh && <PostSignIn />}
          <PageBoundary resetKey={pathname}>
            <Suspense fallback={<Panel><Skeleton lines={6} /></Panel>}>
              <Routes>
                <Route path="/" element={<Home />} />
                <Route path="/accounts" element={<Accounts />} />
                <Route path="/accounts/:id" element={<AccountDetail />} />
                <Route path="/pay" element={<PayHub />} />
                <Route path="/pay/own" element={<Transfer key="own" kind="own" />} />
                <Route path="/pay/combank" element={<Transfer key="combank" kind="combank" />} />
                <Route path="/pay/other" element={<Transfer key="other" kind="other" />} />
                <Route path="/pay/bill" element={<BillPay />} />
                <Route path="/pay/qr" element={<QrPay />} />
                <Route path="/pay/card" element={<CardPay />} />
                <Route path="/pay/payees" element={<Payees />} />
                <Route path="/pay/scheduled" element={<ScheduledPayments />} />
                <Route path="/cards" element={<Cards />} />
                <Route path="/deposits" element={<Deposits />} />
                <Route path="/deposits/new" element={<OpenDeposit />} />
                <Route path="/loans/:id" element={<LoanDetail />} />
                <Route path="/insights" element={<Insights />} />
                <Route path="/notifications" element={<Notifications />} />
                <Route path="/settings" element={<SettingsPage />} />
                <Route path="/settings/:section" element={<SettingsPage />} />
                <Route path="*" element={<NotFound />} />
              </Routes>
            </Suspense>
          </PageBoundary>
        </Shell>
      )}
    </MotionConfig>
  );
}
