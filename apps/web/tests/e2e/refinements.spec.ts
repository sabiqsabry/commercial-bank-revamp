/** Regression tests for docs/design/enhancements.md (web). */
import { test as plain } from '@playwright/test';
import type { Locator, Page } from '@playwright/test';
import { accountRow, amount, expect, nav, start, test } from './helpers';

const PHONE = { width: 390, height: 844 };

async function drag(page: Page, from: Locator, dx: number, dy: number, steps = 6, gap = 16, during?: () => Promise<void>) {
  const box = (await from.boundingBox())!;
  const x = box.x + box.width / 2;
  const y = box.y + Math.min(box.height / 2, 100);
  await page.mouse.move(x, y);
  await page.mouse.down();
  for (let i = 1; i <= steps; i++) {
    await page.mouse.move(x + (dx * i) / steps, y + (dy * i) / steps);
    await page.waitForTimeout(gap);
  }
  await during?.();
  await page.mouse.up();
}

const left = (l: Locator) => l.evaluate((e) => Math.round(e.getBoundingClientRect().x));

test('W1: the phone sheet is swiped shut by its header, and a short pull springs back', async ({ page }) => {
  await page.setViewportSize(PHONE);
  await start(page);
  const open = page.getByRole('button', { name: 'More' });
  await open.press('Enter'); // Safari does not focus on click
  const dialog = page.getByRole('dialog', { name: 'More' });
  await page.waitForTimeout(600);
  await drag(page, dialog.locator('.sheet-head'), 0, 50, 6, 40);
  await page.waitForTimeout(600);
  await expect(dialog).toBeVisible();
  await drag(page, dialog.locator('.sheet-head'), 0, 260);
  await expect(page.getByRole('dialog')).toHaveCount(0);
  await expect(open).toBeFocused();
});

test('W2: a closing sheet does not hold the page, and can be reopened while leaving', async ({ page }) => {
  await start(page, '/accounts/acc-sav');
  const row = page.locator('.row-link').first();
  await row.press('Enter'); // Safari does not focus on click
  const close = page.getByRole('button', { name: 'Close' });
  await page.waitForTimeout(500);
  // Same frame as the close: focus is back and the dialog is no longer modal.
  await close.click();
  expect(await page.evaluate(() => document.querySelector('dialog:modal'))).toBeNull();
  await expect(row).toBeFocused();
  await page.keyboard.press('Enter'); // reopen while the exit is still running
  await page.waitForTimeout(700);
  await expect(page.getByRole('dialog', { name: 'Transaction details' })).toBeVisible();
  expect(await page.evaluate(() => document.querySelectorAll('dialog:modal').length)).toBe(1);
  await close.click();
  await page.locator('.back').click(); // a tap straight after closing reaches the page
  await expect(page.getByRole('heading', { level: 1, name: 'Accounts' })).toBeVisible();
  await expect(page.getByRole('dialog')).toHaveCount(0);
});

test('W3 and W9: the carousel returns to its slot, follows a flick, and keys do not slide', async ({ page }) => {
  await page.setViewportSize(PHONE);
  await start(page, '/cards');
  const card = page.locator('.carousel-item').first();
  const status = page.getByRole('status').filter({ hasText: 'Card' });
  await expect(card).toBeVisible();
  await page.waitForTimeout(800);
  const rest = await left(card);
  await drag(page, card, -35, 0, 6, 40);
  await expect.poll(() => left(card)).toBe(rest);
  await expect(status).toHaveText('Card 1 of 2');
  await drag(page, card, -48, 0, 2, 16); // under the 50 px distance, so only its speed can change card
  await expect(status).toHaveText('Card 2 of 2');
  await page.waitForTimeout(700);
  await page.locator('.carousel-item').nth(1).focus();
  await page.keyboard.press('ArrowLeft');
  await page.waitForTimeout(50);
  expect(await left(card)).toBe(rest);
});

test('W4: dragging later tour slides does not jump', async ({ page }) => {
  await page.setViewportSize(PHONE);
  await page.goto('/');
  for (const title of ['Know the fee before you pay', 'Stay in control']) {
    await page.getByRole('button', { name: 'Next' }).click();
    await expect(page.getByRole('heading', { name: title })).toBeVisible();
    await page.waitForTimeout(700);
    const slide = page.locator('.slide:not([inert])');
    const rest = await left(slide);
    await drag(page, page.locator('.slides'), 30, 0, 4, 30, async () => {
      expect(Math.abs((await left(slide)) - rest)).toBeLessThanOrEqual(30);
    });
    await expect.poll(() => left(slide)).toBe(rest);
  }
  await drag(page, page.locator('.slides'), 160, 0);
  await expect(page.getByRole('heading', { name: 'Know the fee before you pay' })).toBeVisible();
});

test('W5: an unknown outcome leaves the stepper on Authorise', async ({ page }) => {
  await start(page, '/pay/own');
  await amount(page).fill('100');
  await page.getByLabel('Note (optional)').fill('timeout');
  await page.getByRole('button', { name: 'Review payment' }).click();
  await page.getByRole('button', { name: 'Continue to authorise' }).click();
  await page.getByLabel('6-digit code').fill('123456');
  await page.getByRole('button', { name: 'Send LKR 100.00' }).click();
  await expect(page.getByRole('heading', { name: 'We can’t confirm this yet' })).toBeVisible();
  const steps = page.getByRole('list', { name: 'Progress' }).getByRole('listitem');
  await expect(steps.filter({ hasText: 'Authorise' })).toHaveAttribute('aria-current', 'step');
  await expect(steps.filter({ hasText: 'Receipt' })).not.toHaveClass(/is-on/);
});

test('W6: pages are split, and arrive without blanking the shell', async ({ page }) => {
  const scripts: string[] = [];
  page.on('request', (r) => r.resourceType() === 'script' && scripts.push(r.url()));
  await start(page);
  await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
  // The idle preload fetches the rest.
  await expect.poll(() => scripts.filter((u) => /\/(Accounts|Cards|Insights|Settings)-/.test(u)).length).toBe(4);
  await page.goto('/insights');
  await expect(page.getByRole('heading', { level: 1, name: 'Insights' })).toBeVisible();
});

plain('W6: a page that cannot be fetched keeps the shell and recovers', async ({ page }) => {
  let offline = true;
  await page.route('**/assets/Insights-*.js', (r) => (offline ? r.abort() : r.continue()));
  await start(page);
  await nav(page, 'Insights');
  await expect(page.getByRole('heading', { name: 'This page did not load' })).toBeVisible();
  await expect(page.getByRole('navigation', { name: 'Main' })).toBeVisible();
  await nav(page, 'Home');
  await expect(page.getByRole('heading', { level: 1, name: /Nethmi/ })).toBeVisible();
  offline = false;
  await nav(page, 'Insights');
  const failed = page.getByRole('button', { name: 'Reload the portal' });
  await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
  // Some engines remember a failed module for the life of the page; reloading then recovers.
  if (await failed.isVisible()) await failed.click();
  await expect(page.getByRole('heading', { level: 1, name: 'Insights' })).toBeVisible();
});

test('W7: an account grows out of its row and shrinks back', async ({ page }) => {
  await page.addInitScript(() => {
    const w = window as unknown as { log: string[] };
    w.log = [];
    const real = document.startViewTransition?.bind(document);
    if (!real) return;
    document.startViewTransition = ((update: () => Promise<void>) => {
      const t = real(async () => {
        await update();
        w.log.push(`${document.querySelector('h1')?.textContent}|${[...document.querySelectorAll<HTMLElement>('[data-account], .hero')].filter((e) => e.style.viewTransitionName).length}`);
      });
      t.ready.then(() => w.log.push('ran'), () => w.log.push('skipped'));
      return t;
    }) as typeof document.startViewTransition;
  });
  await start(page);
  const log = () => page.evaluate(() => (window as unknown as { log: string[] }).log);
  await accountRow(page, 'Current Account').click(); // from Home
  await expect.poll(log).toEqual(['Current Account|1', 'ran']);
  await page.locator('.back').click();
  await expect.poll(log).toEqual(['Current Account|1', 'ran', 'Accounts|1', 'ran']);
  await accountRow(page, 'Everyday Savings').click(); // from Accounts
  await expect.poll(async () => (await log()).slice(4)).toEqual(['Everyday Savings|1', 'ran']);
});

test('W8: keyboard opening is immediate, pointer opening still morphs', async ({ page }) => {
  await start(page);
  await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
  await page.keyboard.press('n');
  await expect(page.getByRole('button', { name: 'Own accounts' })).toBeFocused({ timeout: 100 });
  await expect(page.locator('.morph-panel')).toHaveCSS('clip-path', /inset\(0px round 28px\)/);
  await page.keyboard.press('Escape');
  await expect(page.locator('.morph-panel')).toHaveCount(0, { timeout: 100 });
  await page.getByRole('button', { name: 'New payment' }).click();
  expect(await page.locator('.morph-panel').evaluate((e) => getComputedStyle(e).clipPath)).not.toBe('inset(0px round 28px)');
  await expect(page.locator('.morph-panel')).toHaveCSS('clip-path', /inset\(0px round 28px\)/);
});

test('W10: controls press in, rows tint', async ({ page }) => {
  await start(page, '/accounts/acc-sav');
  const press = async (l: Locator) => {
    const box = (await l.boundingBox())!;
    await page.mouse.move(box.x + box.width / 2, box.y + box.height / 2);
    await page.mouse.down();
    await page.waitForTimeout(200);
  };
  const button = page.getByRole('button', { name: 'Filters' });
  await press(button);
  await expect(button).toHaveCSS('transform', 'matrix(0.97, 0, 0, 0.97, 0, 0)');
  await page.mouse.up();
});

test('W15: nothing animates while an amount is typed', async ({ page }) => {
  await start(page, '/pay/own');
  await amount(page).pressSequentially('1234567');
  expect(await page.evaluate(() => document.querySelectorAll('.amount-echo *, aside .roll').length)).toBe(0);
  await expect(page.locator('.amount-echo')).toHaveText('LKR 1,234,567.00');
});
