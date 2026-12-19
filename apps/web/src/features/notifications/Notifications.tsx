import { useState } from 'react';
import { Link } from 'react-router';
import { Banknote, Receipt, ShieldAlert } from 'lucide-react';
import { useBank, useRepo } from '../../data/context';
import { formatDateTime } from '../../domain/format';
import type { Notification } from '../../domain/models';
import { Sheet } from '../../design/overlays';
import { Button, cx, Empty, PageHead, Panel } from '../../design/ui';

const icons = { bill: Receipt, security: ShieldAlert, money: Banknote };
const links: Record<string, [string, string]> = {
  bill: ['/pay/bill?biller=b3', 'Pay this bill'],
  security: ['/settings/security', 'Review devices'],
  money: ['/accounts/all', 'See transactions'],
};

export function Notifications() {
  const { notifications } = useBank();
  const repo = useRepo();
  const [openId, setOpen] = useState<string | null>(null);
  const open = notifications.find((n) => n.id === openId);
  const unread = notifications.filter((n) => !n.read);
  const show = (n: Notification) => {
    setOpen(n.id);
    repo.markNotificationsRead([n.id]);
  };
  return (
    <>
      <PageHead title="Notifications" sub={unread.length ? `${unread.length} unread` : 'All read'}>
        <Button disabled={!unread.length} onClick={() => repo.markNotificationsRead(unread.map((n) => n.id))}>Mark all as read</Button>
      </PageHead>
      <Panel flush>
        <ul className="list">
          {notifications.map((n) => {
            const Icon = icons[n.kind as keyof typeof icons] ?? Banknote;
            return (
              <li key={n.id}>
                <button type="button" className={cx('list-row tall', !n.read && 'is-unread')} onClick={() => show(n)}>
                  <span className="cat-icon" aria-hidden="true"><Icon size={18} /></span>
                  <span className="grow">
                    <strong>{n.title}</strong>
                    <span className="muted small">{n.body}</span>
                    <span className="muted small">{formatDateTime(n.date)}</span>
                  </span>
                  {!n.read && <span className="unread">Unread</span>}
                </button>
              </li>
            );
          })}
        </ul>
        {!notifications.length && <Empty title="No notifications" />}
      </Panel>
      <Sheet open={Boolean(open)} onClose={() => setOpen(null)} title={open?.title ?? 'Notification'}>
        {open && (
          <div className="stack">
            <p className="muted small">{formatDateTime(open.date)}</p>
            <p>{open.body}</p>
            {links[open.kind] && <Link className="btn btn-primary" to={links[open.kind]![0]}>{links[open.kind]![1]}</Link>}
          </div>
        )}
      </Sheet>
    </>
  );
}
