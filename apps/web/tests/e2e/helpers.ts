import { expect, test as base, type Page } from '@playwright/test';

/** Fails any test that logs a console error or talks to another origin. */
export const test = base.extend<{ guard: void }>({
  guard: [
    async ({ page }, use) => {
      const problems: string[] = [];
      page.on('console', (m) => m.type() === 'error' && problems.push(m.text()));
      page.on('pageerror', (e) => problems.push(e.message));
      page.on('request', (r) => !/^(http:\/\/localhost:4173|data:|blob:)/.test(r.url()) && problems.push(`external ${r.url()}`));
      await use();
      expect(problems).toEqual([]);
    },
    { auto: true },
  ],
});
export { expect };

/** Signed-in session without the intro. Navigate in-app afterwards: a reload resets demo data. */
export async function start(page: Page, path = '/') {
  await page.addInitScript(() => {
    if (sessionStorage.getItem('seeded')) return;
    sessionStorage.setItem('seeded', '1');
    sessionStorage.setItem('cb.auth', '1');
    sessionStorage.setItem('cb.splash', '1');
    localStorage.setItem('cb.onboarded', '1');
  });
  await page.goto(path);
}

export const amount = (page: Page) => page.getByLabel('Amount', { exact: true });

/** Review → authorise → receipt. */
export async function approve(page: Page, button: string, done: string) {
  await expect(page.getByRole('heading', { name: 'Check the details' })).toBeVisible();
  await page.getByRole('button', { name: 'Continue to authorise' }).click();
  await page.getByLabel('6-digit code').fill('123456');
  await page.getByRole('button', { name: button, exact: true }).click();
  await expect(page.getByRole('heading', { name: done })).toBeVisible();
  await expect(page.getByText(/^DEMO9\d+$/)).toBeVisible();
}

export const nav = (page: Page, name: string) => page.getByRole('navigation', { name: 'Main' }).getByRole('link', { name }).click();

export const accountRow = (page: Page, name: string) => page.getByRole('main').getByRole('link', { name: new RegExp(`^${name}`) });
