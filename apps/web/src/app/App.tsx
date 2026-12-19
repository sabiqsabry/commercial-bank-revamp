import { MotionConfig } from 'motion/react';
import { Link, Route, Routes } from 'react-router';
import { Accounts, AccountDetail } from '../features/accounts/Accounts';
import { SignIn } from '../features/auth/SignIn';
import { Cards } from '../features/cards/Cards';
import { Deposits, LoanDetail, OpenDeposit } from '../features/deposits/Deposits';
import { Home } from '../features/home/Home';
import { Insights } from '../features/insights/Insights';
import { Notifications } from '../features/notifications/Notifications';
import { BillPay, CardPay, QrPay } from '../features/pay/Payments';
import { PayHub, Payees, ScheduledPayments } from '../features/pay/PayPages';
import { Transfer } from '../features/pay/Transfer';
import { SettingsPage } from '../features/settings/Settings';
import { Empty, PageHead } from '../design/ui';
import { PostSignIn } from '../features/auth/Splash';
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
  return (
    <MotionConfig reducedMotion={prefs.simple ? 'always' : 'user'}>
      {!signedIn ? (
        <SignIn />
      ) : (
        <Shell>
          {fresh && <PostSignIn />}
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
        </Shell>
      )}
    </MotionConfig>
  );
}
