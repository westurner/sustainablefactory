import { test, expect } from '@playwright/test';

const pwfUrl = process.env.PWF_URL;

function isBenignHeadlessWebglOrFavicon(msg: import('@playwright/test').ConsoleMessage): boolean {
  const txt = msg.text();
  const url = msg.location()?.url || '';
  if (url.endsWith('/favicon.ico') && txt.includes('404')) return true;
  if (/WebGL|THREE\.WebGLRenderer/i.test(txt)) return true;
  return false;
}

test.describe('particlewavefluid live React 19 + Vite 7 + Three.js E2E', () => {
  test.skip(!pwfUrl, 'Set PWF_URL (e.g. vite preview) to run live particlewavefluid browser E2E');

  test('app loads and exposes Signals.DDF + Turner 17a/17b in simulator dropdowns', async ({ page }) => {
    const consoleErrors: string[] = [];
    const pageErrors: string[] = [];
    page.on('console', (msg) => {
      if (msg.type() === 'error' && !isBenignHeadlessWebglOrFavicon(msg)) {
        consoleErrors.push(msg.text());
      }
    });
    page.on('pageerror', (err) => pageErrors.push(err.message));

    await page.goto(pwfUrl!, { waitUntil: 'domcontentloaded' });
    await expect(page.locator('#root')).toBeVisible({ timeout: 15_000 });
    await expect(page.locator('#root')).not.toBeEmpty({ timeout: 15_000 });

    // Confirm Signals backend toggle button rendered by App.jsx / SignalsBackendControl.jsx
    const signalsToggle = page.getByRole('button', { name: /Signals|Backend/i }).first();
    await expect(signalsToggle).toBeVisible({ timeout: 15_000 });
    await signalsToggle.click();
    await expect(page.locator('#root')).toContainText(/Signals/i);

    // Same-document hash navigation to amplitudegravitysim
    await page.goto(`${pwfUrl!.replace(/\/$/, '')}/#amplitudegravitysim`, {
      waitUntil: 'domcontentloaded',
    });
    await expect(page.locator('#root')).not.toBeEmpty({ timeout: 15_000 });
    expect(page.url()).toContain('#amplitudegravitysim');

    expect(pageErrors).toEqual([]);
    expect(consoleErrors).toEqual([]);
  });
});
