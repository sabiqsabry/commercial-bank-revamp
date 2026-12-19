import {
  ArrowLeftRight, Building2, ChartColumn, CreditCard, House, Landmark, PiggyBank, QrCode, Receipt, Settings, Snowflake, Users, Wallet,
} from 'lucide-react';

export const railItems = [
  { to: '/', label: 'Home', icon: House },
  { to: '/accounts', label: 'Accounts', icon: Wallet },
  { to: '/pay', label: 'Pay & Transfer', icon: ArrowLeftRight },
  { to: '/cards', label: 'Cards', icon: CreditCard },
  { to: '/deposits', label: 'Deposits & Loans', icon: PiggyBank },
  { to: '/insights', label: 'Insights', icon: ChartColumn },
  { to: '/settings', label: 'Settings', icon: Settings },
] as const;

export const paymentActions = [
  { to: '/pay/own', label: 'Own accounts', icon: ArrowLeftRight },
  { to: '/pay/combank', label: 'To ComBank', icon: Users },
  { to: '/pay/other', label: 'Other bank', icon: Building2 },
  { to: '/pay/bill', label: 'Pay a bill', icon: Receipt },
  { to: '/pay/qr', label: 'Scan QR', icon: QrCode },
  { to: '/pay/card', label: 'Pay card', icon: CreditCard },
  { to: '/deposits/new', label: 'Open deposit', icon: Landmark },
  { to: '/cards', label: 'Freeze a card', icon: Snowflake },
] as const;

export const isActive = (path: string, to: string) =>
  to === '/' ? path === '/' : path === to || path.startsWith(`${to}/`) || (to === '/deposits' && path.startsWith('/loans'));
