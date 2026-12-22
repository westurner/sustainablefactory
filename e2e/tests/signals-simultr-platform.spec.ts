import { test, expect } from '@playwright/test';

const ALL_19_SIMULATORS = [
  'amplitudegravitysim',
  'simpleattractorsim',
  'sqgblackholesim',
  'ddfblackholesim',
  'quantumcircuitsim',
  'oamsolitonsim',
  'quantumfluidsim',
  'subwaysim2',
  'frcfusionsim',
  'thermalloopsim',
  'railheatsim',
  'railtiesim',
  'halbachlinearmotor',
  'spacetieaccelerator',
  'waveinterferencesim',
  'ftlelabsim',
  'phasesignalsim',
  'twistorspinortrainer',
  'longitudinallasersim',
];

const KEY_SIGNALS_MODEL_IDS = [
  'signals-ddf',
  'turner-17a',
  'turner-17b',
  'rust-fast-circuit',
  'mna-ngspice-oracle',
  'fredkin-cswap',
  'all-optical-lif',
  'plucker-3ch-qfim',
  'rgo-polycbd-ptc',
  'dual-schubert-ns',
  'signals-ptc-floquet',
  'signalsFusionFrc3d',
  'gddfTemCattaneo',
  'signals-cattaneo-gddf-tem',
  'd-vitrimer-cermet',
  'halbach-cylinder-3d',
  'wakefield-3d-qfim',
  'segal-2026-fdtd',
  'dual-schubert-qfim',
  'murch-homodyne-lock',
  'cp1-qfim-bloch',
  'sted_405_532',
];

function isFavicon404(msg: import('@playwright/test').ConsoleMessage): boolean {
  const url = msg.location()?.url || '';
  return url.endsWith('/favicon.ico') && msg.text().includes('404');
}

test.describe('signals-simultr Sphinx Docs E2E', () => {
  test('signals-simultr-plan renders full 19-simulator matrix with zero errors', async ({ page }) => {
    const consoleErrors: string[] = [];
    const pageErrors: string[] = [];
    page.on('console', (msg) => {
      if (msg.type() === 'error' && !isFavicon404(msg)) consoleErrors.push(msg.text());
    });
    page.on('pageerror', (err) => pageErrors.push(err.message));

    await page.goto('/signals-simultr-plan.html', { waitUntil: 'domcontentloaded' });
    await expect(page.locator('h1').first()).toContainText(/signals-simultr/i);
    await expect(page.locator('mjx-container').first()).toBeAttached({ timeout: 15_000 });

    const bodyText = await page.locator('main, article, [role="main"]').first().innerText();
    for (const simKey of ALL_19_SIMULATORS) {
      expect(bodyText, `Missing simulator key ${simKey}`).toContain(simKey);
    }
    for (const modelId of KEY_SIGNALS_MODEL_IDS) {
      expect(bodyText, `Missing Signals model id ${modelId}`).toContain(modelId);
    }

    await expect(page.locator('mjx-merror')).toHaveCount(0);
    expect(consoleErrors).toEqual([]);
    expect(pageErrors).toEqual([]);
  });

  test('unified platform paper renders Mermaid diagram and navigates to plan', async ({ page }) => {
    const consoleErrors: string[] = [];
    const pageErrors: string[] = [];
    page.on('console', (msg) => {
      if (msg.type() === 'error' && !isFavicon404(msg)) consoleErrors.push(msg.text());
    });
    page.on('pageerror', (err) => pageErrors.push(err.message));

    await page.goto('/grassmannian-signals-simultr-unified-platform-paper.html');
    await expect(page.locator('h1').first()).toContainText(/Unified Multi-Physics Simulation Platform/i);

    const chart = page.locator('pre.mermaid').first();
    await chart.evaluate((el) => el.scrollIntoView({ block: 'center' }));
    await expect(chart.locator('svg')).toHaveCount(1, { timeout: 15_000 });
    await expect(page.locator('mjx-merror')).toHaveCount(0);

    const planLink = page.locator('a[href*="signals-simultr-plan.html"]').first();
    await expect(planLink).toBeVisible();
    await planLink.click();
    await expect(page).toHaveURL(/signals-simultr-plan\.html/);
    await expect(page.locator('h1').first()).toContainText(/signals-simultr/i);

    expect(consoleErrors).toEqual([]);
    expect(pageErrors).toEqual([]);
  });
});

test.describe('signals-simultr live tauri-web UI & API E2E', () => {
  const simultrUrl = process.env.SIMULTR_URL;

  test.skip(!simultrUrl, 'Set SIMULTR_URL to run live signals-simultr server E2E checks');

  test('interactive buttons exercise catalog, step, audit, and optical bands endpoints', async ({ page, request }) => {
    const consoleErrors: string[] = [];
    const pageErrors: string[] = [];
    page.on('console', (msg) => {
      if (msg.type() === 'error' && !isFavicon404(msg)) consoleErrors.push(msg.text());
    });
    page.on('pageerror', (err) => pageErrors.push(err.message));

    await page.goto(simultrUrl!);
    await expect(page.locator('h1')).toHaveText('signals-simultr');

    await page.getByRole('button', { name: 'Load Catalog' }).click();
    await expect(page.locator('#out')).toContainText('particlewavefluid_keys');
    const catalog = JSON.parse(await page.locator('#out').innerText());
    expect(catalog.particlewavefluid_keys.length).toBe(19);
    for (const simKey of ALL_19_SIMULATORS) {
      expect(catalog.particlewavefluid_keys).toContain(simKey);
    }

    // Reset params explicitly so the test is idempotent against a reused server
    const baseParams = {
      active_simulator_id: 'A1',
      v_supply: 5.0,
      r_series: 1000.0,
      r_load: 1000.0,
      g_pos: 0.1,
      g_ndr: 0.3,
      g_load: 1.0,
      alpha_ns: 0.05,
      q0: 0.2,
      i_pulse: 2.0,
      i_sat: 1.0,
      link_len_m: 10000.0,
      alpha_db_per_m: 0.005,
      gain_per_station_db: 0.05,
    };
    expect((await request.post(`${simultrUrl}/api/sim/params`, { data: baseParams })).ok()).toBe(true);

    await page.getByRole('button', { name: /Step MNA/i }).click();
    await expect(page.locator('#out')).toContainText('mna_divider_vout_v');
    const stepBefore = JSON.parse(await page.locator('#out').innerText());
    expect(stepBefore.mna_divider_vout_v).toBeCloseTo(2.5, 6);
    expect(stepBefore.step_count).toBeGreaterThanOrEqual(1);

    // Update params via POST /api/sim/params and confirm /api/sim/step updates dynamically
    const paramRes = await request.post(`${simultrUrl}/api/sim/params`, {
      data: { ...baseParams, v_supply: 10.0, r_load: 3000.0 },
    });
    expect(paramRes.ok()).toBe(true);

    await page.getByRole('button', { name: /Step MNA/i }).click();
    await expect.poll(async () => {
      const txt = await page.locator('#out').innerText();
      try {
        return JSON.parse(txt).mna_divider_vout_v;
      } catch {
        return null;
      }
    }).toBeCloseTo(7.5, 6);

    await page.getByRole('button', { name: /Unified 8-Family Audit/i }).click();
    await expect.poll(async () => {
      const txt = await page.locator('#out').innerText();
      try {
        const parsed = JSON.parse(txt);
        return typeof parsed === 'object' && parsed !== null ? Object.keys(parsed).length : 0;
      } catch {
        return 0;
      }
    }, { timeout: 10_000 }).toBeGreaterThan(0);

    await page.getByRole('button', { name: 'Optical Bands' }).click();
    await expect.poll(async () => {
      const txt = await page.locator('#out').innerText();
      try {
        const bands = JSON.parse(txt);
        return Array.isArray(bands) ? bands.length : 0;
      } catch {
        return 0;
      }
    }).toBe(10);

    expect(consoleErrors).toEqual([]);
    expect(pageErrors).toEqual([]);
  });
});
