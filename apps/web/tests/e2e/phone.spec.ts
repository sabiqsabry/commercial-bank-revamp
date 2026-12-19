import { approve, amount, expect, start, test } from './helpers';

test('phone: the dock becomes the payment menu, and a payment completes', async ({ page }) => {
  await start(page);
  const open = page.getByRole('button', { name: 'New payment' });
  await open.click();
  await expect(page.getByRole('button', { name: 'Close payment menu' })).toHaveAttribute('aria-expanded', 'true');
  await page.getByRole('button', { name: 'Own accounts' }).click();
  await amount(page).fill('50');
  await page.getByRole('button', { name: 'Review payment' }).click();
  await approve(page, 'Send LKR 50.00', 'Money moved');
});

test('phone: More sheet, and no page scrolls sideways', async ({ page }) => {
  await start(page);
  await page.getByRole('button', { name: 'More' }).click();
  await page.getByRole('dialog', { name: 'More' }).getByRole('button', { name: 'Insights' }).click();
  await expect(page.getByRole('heading', { level: 1, name: 'Insights' })).toBeVisible();
  for (const path of ['/', '/accounts/acc-sav', '/pay/other', '/cards', '/loans/ln1', '/settings/security']) {
    await page.goto(path);
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    for (const width of [390, 320]) {
      await page.setViewportSize({ width, height: 844 });
      expect(await page.evaluate(() => document.documentElement.scrollWidth - innerWidth), `${path} at ${width}`).toBeLessThanOrEqual(0);
    }
  }
});
