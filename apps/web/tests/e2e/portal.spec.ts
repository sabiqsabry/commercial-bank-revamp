import { expect, nav, start, test } from './helpers';

test('freeze, unfreeze and block a card', async ({ page }) => {
  await start(page, '/cards');
  const panel = page.getByRole('region', { name: 'Debit Platinum' });
  await page.getByRole('button', { name: 'Freeze card' }).click();
  await expect(page.getByRole('button', { name: /Debit Platinum, ending 4821, Frozen/ })).toBeVisible();
  await expect(panel.getByRole('button', { name: /Frozen, change card status/ })).toBeVisible();
  await panel.getByRole('button', { name: /change card status/ }).click();
  await page.getByRole('button', { name: 'Active', exact: true }).click();
  await expect(page.getByRole('button', { name: /ending 4821, Active/ })).toBeVisible();

  await page.getByRole('button', { name: 'Lost or stolen' }).click();
  const dialog = page.getByRole('dialog', { name: 'Block this card?' });
  await expect(dialog.getByRole('button', { name: 'Block card permanently' })).toBeDisabled();
  await dialog.getByLabel('What happened?').selectOption('Lost');
  await dialog.getByRole('button', { name: 'Block card permanently' }).click();
  await expect(page.getByRole('button', { name: /ending 4821, Blocked/ })).toBeVisible();
  await expect(page.getByRole('button', { name: 'Freeze card' })).toBeDisabled();
});

test('theme switches, persists across reload and applies before the app loads', async ({ page }) => {
  await page.emulateMedia({ colorScheme: 'light' });
  await start(page);
  const html = page.locator('html');
  await expect(html).toHaveAttribute('data-theme', 'light');
  await page.getByRole('button', { name: 'Theme' }).click();
  await page.getByRole('button', { name: 'Dark' }).click();
  await expect(html).toHaveAttribute('data-theme', 'dark');
  await expect(page.locator('body')).toHaveCSS('background-color', 'rgb(11, 22, 34)');
  await page.route('**/assets/*.js', (r) => r.fulfill({ body: '', contentType: 'text/javascript' }));
  await page.reload();
  await expect(html).toHaveAttribute('data-theme', 'dark'); // set by theme.js with no app code
  await page.unroute('**/assets/*.js');
  await page.reload();
  await nav(page, 'Settings');
  await page.getByRole('link', { name: 'Appearance' }).click();
  await page.getByRole('radio', { name: 'Follow my device' }).check();
  await expect(html).toHaveAttribute('data-theme', 'light');
  await page.emulateMedia({ colorScheme: 'dark' });
  await expect(html).toHaveAttribute('data-theme', 'dark');
});

test('history search, filters, detail drawer and statement download', async ({ page }) => {
  await start(page, '/accounts/acc-sav');
  await page.getByRole('searchbox', { name: 'Search history' }).fill('netflix');
  await expect(page.getByRole('status').filter({ hasText: 'transaction' })).toContainText(/^\d{1,2} transactions?/);
  const first = page.getByRole('button', { name: 'Netflix' }).first();
  await first.press('Enter'); // Safari does not focus on click, so open by keyboard to check focus return
  const drawer = page.getByRole('dialog', { name: 'Transaction details' });
  await expect(drawer).toContainText('Reference');
  const receipt = page.waitForEvent('download');
  await drawer.getByRole('button', { name: 'Download receipt' }).click();
  expect((await receipt).suggestedFilename()).toMatch(/^receipt-DEMO\d+\.txt$/);
  await page.keyboard.press('Escape');
  await expect(first).toBeFocused();
  await page.getByRole('button', { name: 'Money in' }).click();
  await expect(page.getByText('No transactions found')).toBeVisible();
  await page.getByRole('button', { name: 'Clear filters' }).click();
  await page.getByRole('button', { name: 'Statement' }).click();
  const statement = page.waitForEvent('download');
  await page.getByRole('button', { name: 'Get statement' }).click();
  expect((await statement).suggestedFilename()).toMatch(/\.csv$/);
});

test('keyboard: shortcuts, the new payment menu and focus return', async ({ page }) => {
  await start(page);
  await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
  await page.keyboard.press('/');
  await expect(page.getByRole('textbox', { name: 'Search transactions' })).toBeFocused();
  await page.keyboard.type('salary');
  await page.keyboard.press('Enter');
  await expect(page.getByRole('searchbox', { name: 'Search history' })).toHaveValue('salary');
  await page.locator('body').click({ position: { x: 700, y: 120 } });
  await page.keyboard.press('n');
  await expect(page.getByRole('button', { name: 'Own accounts' })).toBeFocused();
  await page.keyboard.press('ArrowRight');
  await expect(page.getByRole('button', { name: 'To ComBank' })).toBeFocused();
  await page.keyboard.press('Escape');
  const trigger = page.getByRole('button', { name: 'New payment' });
  await expect(trigger).toBeFocused();
  await expect(trigger).toHaveAttribute('aria-expanded', 'false');
});

test('add and remove payee, remove device, lower a limit, read notifications', async ({ page }) => {
  await start(page, '/pay/payees');
  await page.getByRole('button', { name: 'Add payee' }).click();
  const sheet = page.getByRole('dialog', { name: 'Add a payee' });
  await sheet.getByLabel('Bank').selectOption('Union Bank');
  await sheet.getByLabel('Account number').fill('123456789');
  await sheet.getByLabel('Account holder’s name').fill('Fictional Person');
  await sheet.getByRole('button', { name: 'Save payee' }).click();
  await page.getByRole('button', { name: 'Remove Fictional Person' }).click();
  await page.getByRole('button', { name: 'Remove payee' }).click();
  await expect(page.getByText('Fictional Person')).toHaveCount(0);

  await nav(page, 'Settings');
  await page.getByRole('link', { name: 'Security' }).click();
  await page.getByRole('button', { name: 'Remove Galaxy S24' }).click();
  await page.getByRole('button', { name: 'Remove device' }).click();
  await expect(page.getByText('Galaxy S24')).toHaveCount(0);

  await page.getByRole('link', { name: 'Transaction limits' }).click();
  await page.getByLabel('QR payments').fill('1000');
  await page.getByRole('button', { name: 'Save limits' }).click();
  await page.getByLabel('6-digit code').fill('123456');
  await page.getByRole('button', { name: 'Confirm limits' }).click();
  await expect(page.getByText('Limits saved')).toBeVisible();

  await page.getByRole('button', { name: /Notifications, 2 unread/ }).click();
  await page.getByRole('button', { name: 'Mark all as read' }).click();
  await expect(page.getByText('All read')).toBeVisible();
});

test('hidden balances and the simple view', async ({ page }) => {
  await start(page);
  await page.getByRole('button', { name: 'Hide balances' }).first().click();
  await expect(page.getByRole('main')).not.toContainText('LKR 1,741,952.50');
  await nav(page, 'Settings');
  await page.getByRole('link', { name: 'Appearance' }).click();
  await page.getByRole('switch', { name: /Larger text/ }).click();
  await expect(page.locator('html')).toHaveCSS('font-size', '19px');
});

test('reduced motion: final values at once, no movement, no autoplay', async ({ page }) => {
  await page.emulateMedia({ reducedMotion: 'reduce' });
  await page.goto('/');
  await expect(page.getByRole('heading', { name: 'See where you stand' })).toBeVisible();
  await expect(page.getByRole('button', { name: 'Pause' })).toHaveCount(0);
  await page.getByRole('button', { name: 'Skip tour' }).click();
  await page.getByRole('button', { name: /fingerprint or face/ }).click();
  await expect(page.getByRole('heading', { level: 1, name: /Nethmi/ })).toBeVisible();
  await nav(page, 'Insights');
  const first = page.locator('.totals dd').first();
  await expect(first.locator('[aria-hidden]')).toContainText('LKR'); // written just after the page mounts
  const value = await first.innerText();
  await page.waitForTimeout(800);
  expect(await first.innerText()).toBe(value);
  await page.getByRole('button', { name: 'New payment' }).click();
  await expect(page.locator('.morph-panel')).toHaveCSS('width', '420px');
});

test('idle session warns first and can be extended', async ({ page }) => {
  // Only Date.now is moved forward; Playwright's fake clock would also stall the animations.
  await page.addInitScript(() => {
    const real = Date.now.bind(Date);
    (window as unknown as { skip: number }).skip = 0;
    Date.now = () => real() + (window as unknown as { skip: number }).skip;
  });
  const skip = (ms: number) => page.evaluate((ms) => void ((window as unknown as { skip: number }).skip += ms), ms);
  await start(page);
  await expect(page.getByRole('navigation', { name: 'Main' })).toBeVisible();
  await skip(305_000);
  await page.getByRole('button', { name: 'Stay signed in' }).click();
  await expect(page.getByRole('dialog')).toHaveCount(0);
  await skip(370_000);
  await expect(page.getByText('You were signed out after a period of inactivity.')).toBeVisible();
});
