import { expect, test } from '@playwright/test';

test('home page renders in Swedish', async ({ page }) => {
  const errors: string[] = [];
  page.on('pageerror', (err) => errors.push(err.message));

  await page.goto('/');
  await expect(page.getByText('GrannLån', { exact: true })).toBeVisible();
  await expect(page.getByText('Låna av grannen, betala med poäng.')).toBeVisible();
  expect(errors).toEqual([]);
});
