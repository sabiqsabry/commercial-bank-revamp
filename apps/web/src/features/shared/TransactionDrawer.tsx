import { Download, Printer } from 'lucide-react';
import { useBank } from '../../data/context';
import { formatDateTime, formatMoney, maskAccount } from '../../domain/format';
import type { Transaction } from '../../domain/models';
import { categoryNames } from '../../domain/analytics';
import { Sheet } from '../../design/overlays';
import { Button, CategoryIcon, Facts } from '../../design/ui';
import { downloadText, receiptText } from './files';

export function TransactionDrawer({ txn, onClose }: { txn: Transaction | null; onClose: () => void }) {
  const { accounts } = useBank();
  const account = accounts.find((a) => a.id === txn?.accountId);
  const rows: [string, string][] = txn && account
    ? [
        ['Status', txn.status === 'completed' ? 'Completed' : 'Pending'],
        ['Date', formatDateTime(txn.date)],
        [txn.amount < 0 ? 'Paid to' : 'Received from', txn.counterparty],
        [txn.amount < 0 ? 'From account' : 'To account', `${account.name} ${maskAccount(account.number)}`],
        ['Method', txn.method],
        ['Category', categoryNames[txn.category] ?? txn.category],
        ...(txn.note ? [['Note', txn.note] as [string, string]] : []),
        ['Reference', txn.reference],
      ]
    : [];
  return (
    <Sheet open={txn !== null} onClose={onClose} title="Transaction details">
      {txn && account && (
        <div className="receipt printable">
          <CategoryIcon category={txn.category} />
          <p className="receipt-title">{txn.title}</p>
          <p className="big num">{formatMoney(txn.amount, account.currency, true)}</p>
          <p className="muted small">{txn.amount < 0 ? 'Money out' : 'Money in'}</p>
          <Facts rows={rows} />
          <div className="actions no-print">
            <Button icon={Download} onClick={() => downloadText(`receipt-${txn.reference}.txt`, receiptText([['Amount', formatMoney(txn.amount, account.currency, true)], ...rows]))}>
              Download receipt
            </Button>
            <Button icon={Printer} onClick={() => window.print()}>Print</Button>
          </div>
          <p className="muted small">Unofficial concept · demo data</p>
        </div>
      )}
    </Sheet>
  );
}
