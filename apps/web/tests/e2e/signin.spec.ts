import { expect, test } from './helpers';

test('first visit: splash, skippable tour, password, OTP', async ({ page }) => {
  await page.goto('/');
  await expect(page.getByRole('heading', { name: 'See where you stand' })).toBeVisible();
  await page.getByRole('button', { name: 'Next' }).click();
  await expect(page.getByRole('heading', { name: 'Know the fee before you pay' })).toBeVisible();
  await page.getByRole('button', { name: 'Pause' }).click();
  await page.getByRole('button', { name: 'Skip tour' }).click();
  await expect(page.getByText('Unofficial redesign concept · demo data').first()).toBeVisible();

  await page.getByRole('button', { name: 'Continue' }).click();
  await expect(page.getByText('Enter your username.')).toBeVisible();
  await page.getByLabel('Username').fill('demo');
  await page.keyboard.press('Enter');
  await page.getByLabel('Password', { exact: true }).fill('wrong');
  await page.keyboard.press('Enter');
  await expect(page.getByRole('alert')).toContainText('4 attempts left');
  await page.getByLabel('Password', { exact: true }).fill('demo1234');
  await page.keyboard.press('Enter');
  await page.getByLabel('6-digit code').fill('123456');
  await page.getByRole('button', { name: 'Verify and sign in' }).click();
  await expect(page.getByRole('heading', { level: 1, name: /Nethmi/ })).toBeVisible();

  await page.getByRole('button', { name: /Account menu/ }).click();
  await page.getByRole('button', { name: 'Sign out' }).click();
  await expect(page.getByRole('heading', { name: 'Sign in' })).toBeVisible();
});

test('simulated biometric signs in, and can be cancelled with focus returned', async ({ page }) => {
  await page.addInitScript(() => localStorage.setItem('cb.onboarded', '1'));
  await page.goto('/');
  const button = page.getByRole('button', { name: /fingerprint or face/ });
  await button.press('Enter'); // Safari does not focus on click
  await expect(page.getByRole('dialog', { name: 'Confirm it’s you' })).toBeVisible();
  await page.keyboard.press('Escape');
  await expect(page.getByRole('dialog')).toHaveCount(0);
  await expect(button).toBeFocused();
  await button.click();
  await expect(page.getByRole('heading', { level: 1, name: /Nethmi/ })).toBeVisible();
});
