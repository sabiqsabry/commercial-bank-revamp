import { accountRow, amount, approve, expect, nav, start, test } from './helpers';

test('own accounts: both balances and history change', async ({ page }) => {
  await start(page, '/pay/own');
  await amount(page).fill('10000');
  await page.getByRole('button', { name: 'Review payment' }).click();
  await approve(page, 'Send LKR 10,000.00', 'Money moved');
  await page.getByRole('main').getByRole('link', { name: 'Done' }).click();
  await expect(accountRow(page, 'Everyday Savings')).toContainText('LKR 477,652.50');
  await expect(accountRow(page, 'Current Account')).toContainText('LKR 1,264,300.00');
  await expect(page.getByRole('button', { name: 'From Everyday Savings' })).toBeVisible();
});

test('within ComBank to a new payee, who is then saved', async ({ page }) => {
  await start(page, '/pay/combank');
  await page.getByLabel('Account number').fill('123');
  await page.getByLabel('Account holder’s name').fill('Sample Person');
  await amount(page).fill('2500');
  await page.getByRole('button', { name: 'Review payment' }).click();
  await expect(page.getByText('A ComBank account number has 10 digits.')).toBeVisible();
  await expect(page.getByLabel('Account number')).toBeFocused();
  await page.getByLabel('Account number').fill('8000009999');
  await page.getByRole('switch', { name: 'Save as a payee' }).click();
  await page.getByRole('button', { name: 'Review payment' }).click();
  await approve(page, 'Send LKR 2,500.00', 'Money sent');
  await nav(page, 'Pay & Transfer');
  await page.getByRole('link', { name: 'All payees' }).click();
  await expect(page.getByRole('cell', { name: '8000009999' })).toBeVisible();
});

for (const [rail, fee, total, left] of [
  ['CEFTS', 'LKR 25.00', 'LKR 12,525.00', 'LKR 475,127.50'],
  ['SLIPS', 'LKR 25.00', 'LKR 12,525.00', 'LKR 475,127.50'],
  ['RTGS', 'LKR 400.00', 'LKR 12,900.00', 'LKR 474,752.50'],
] as const) {
  test(`other bank by ${rail}: fee shown before approval and charged`, async ({ page }) => {
    await start(page, '/pay/other?payee=p2');
    await amount(page).fill('12500');
    await page.getByRole('radio', { name: new RegExp(rail) }).check();
    await page.getByLabel('Purpose of payment').selectOption('Rent');
    await page.getByRole('button', { name: 'Review payment' }).click();
    const review = page.locator('dl.facts').last();
    await expect(review).toContainText(fee);
    await expect(review).toContainText(total);
    await expect(review).toContainText('003020004512');
    await approve(page, 'Send LKR 12,500.00', 'Money sent');
    await nav(page, 'Accounts');
    await expect(accountRow(page, 'Everyday Savings')).toContainText(left);
  });
}

test('insufficient funds and daily limit are refused on the form', async ({ page }) => {
  await start(page, '/pay/own');
  await amount(page).fill('600000');
  await page.getByRole('button', { name: 'Review payment' }).click();
  await expect(page.getByRole('alert')).toContainText('Not enough funds');
  await page.goto('/pay/other?payee=p2');
  await amount(page).fill('500001');
  await amount(page).blur();
  await expect(page.getByRole('alert')).toContainText('daily limit');
});

test('scheduled and repeating transfers move no money and can be cancelled', async ({ page }) => {
  await start(page, '/pay/combank?payee=p1');
  await amount(page).fill('1500');
  await page.getByRole('button', { name: 'Repeat' }).click();
  await page.getByRole('button', { name: 'Review payment' }).click();
  await approve(page, 'Schedule LKR 1,500.00', 'Payment scheduled');
  await page.getByRole('link', { name: 'View scheduled' }).click();
  await expect(page.getByRole('row', { name: /Kasun Fernando/ })).toContainText('Monthly');
  await page.getByRole('button', { name: 'Cancel Kasun Fernando' }).click();
  await page.getByRole('button', { name: 'Cancel payment' }).click();
  await expect(page.getByRole('row', { name: /Kasun Fernando/ })).toHaveCount(0);
  await nav(page, 'Accounts');
  await expect(accountRow(page, 'Everyday Savings')).toContainText('LKR 487,652.50');
});

test('bill payment to a saved biller', async ({ page }) => {
  await start(page, '/pay/bill?biller=b3');
  await page.getByRole('button', { name: /Amount due/ }).click();
  await page.getByRole('button', { name: 'Review payment' }).click();
  await approve(page, 'Pay LKR 8,420.00', 'Bill paid');
  await page.getByRole('main').getByRole('link', { name: 'Done' }).click();
  await expect(accountRow(page, 'Everyday Savings')).toContainText('LKR 479,232.50');
  await expect(page.getByRole('link', { name: 'Pay Home power' })).toHaveCount(0);
});

test('QR payment (simulated scanner)', async ({ page }) => {
  await start(page, '/pay/qr');
  await page.getByRole('button', { name: /Sample Bakery/ }).click();
  await page.getByRole('button', { name: 'Review payment' }).click();
  await approve(page, 'Pay LKR 1,450.00', 'Payment made');
});

test('credit card payment reduces what is owed', async ({ page }) => {
  await start(page, '/pay/card');
  await page.getByRole('radio', { name: /Minimum due/ }).check();
  await page.getByRole('button', { name: 'Review payment' }).click();
  await approve(page, 'Pay LKR 6,741.00', 'Card payment made');
  await nav(page, 'Cards');
  await page.getByRole('button', { name: 'Next card' }).click();
  await expect(page.getByRole('region', { name: 'World Credit' })).toContainText('LKR 128,079.00');
});

test('open a fixed deposit with a maturity preview', async ({ page }) => {
  await start(page, '/deposits/new');
  await page.getByLabel('Amount to deposit').fill('100000');
  await expect(page.getByRole('complementary', { name: 'Summary' })).toContainText('LKR 109,500.00');
  await page.getByRole('button', { name: 'Review deposit' }).click();
  await approve(page, 'Deposit LKR 100,000.00', 'Deposit opened');
  await nav(page, 'Deposits & Loans');
  await expect(page.getByRole('heading', { name: '12 month deposit' })).toHaveCount(2);
});

test('wrong code keeps the entry; unknown outcome offers no blind retry', async ({ page }) => {
  await start(page, '/pay/own');
  await amount(page).fill('100');
  await page.getByLabel('Note (optional)').fill('timeout');
  await page.getByRole('button', { name: 'Review payment' }).click();
  await page.getByRole('button', { name: 'Continue to authorise' }).click();
  await page.getByLabel('6-digit code').fill('000000');
  await page.getByRole('button', { name: 'Send LKR 100.00' }).click();
  await expect(page.getByRole('alert')).toContainText('code is not right');
  await page.getByLabel('6-digit code').fill('123456');
  await page.getByRole('button', { name: 'Send LKR 100.00' }).click();
  await expect(page.getByRole('heading', { name: 'We can’t confirm this yet' })).toBeVisible();
  await expect(page.getByRole('button', { name: /Send|again/i })).toHaveCount(0);
});

test('going back from review keeps what was typed', async ({ page }) => {
  await start(page, '/pay/own');
  await amount(page).fill('321');
  await page.getByRole('button', { name: 'Review payment' }).click();
  await page.getByRole('button', { name: 'Edit details' }).click();
  await expect(amount(page)).toHaveValue('321.00');
});
