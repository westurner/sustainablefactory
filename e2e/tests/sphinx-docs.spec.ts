import { test, expect } from '@playwright/test';

test.describe('Sphinx Docs - index.html', () => {
  test('page loads with correct title', async ({ page }) => {
    await page.goto('/');
    await expect(page).toHaveTitle(/Sustainable Factory.*documentation/i);
  });

  test('main heading is visible', async ({ page }) => {
    await page.goto('/');
    await expect(page.locator('h1').first()).toBeVisible();
  });

  test('MathJax typesets equations on the Huygens paper page', async ({ page }) => {
    const consoleErrors: string[] = [];
    const pageErrors: string[] = [];
    page.on('console', (message) => {
      if (message.type() === 'error') consoleErrors.push(message.text());
    });
    page.on('pageerror', (error) => pageErrors.push(error.message));

    await page.goto(
      '/grassmannian-huygens-double-slit-oam-paper.html#why-real-positive-gr-ge-0-2-4-crossing-minors-have-a-50-unphased-errorand-how-complex-gr-mathbb-c-2-4-eliminates-it'
    );

    const renderedMath = page.locator('mjx-container');
    await expect(renderedMath.first()).toBeAttached({ timeout: 15_000 });
    expect(await renderedMath.count()).toBeGreaterThan(0);
    await expect(page.locator('mjx-merror')).toHaveCount(0);
    await expect(
      page.locator('script[src*="docindex-search.js"][type="module"]')
    ).toHaveCount(1);
    expect(consoleErrors).toEqual([]);
    expect(pageErrors).toEqual([]);
  });

  for (const colorScheme of ['light', 'dark'] as const) {
    test(`heat-pump Mermaid labels fit without title overlap in ${colorScheme} mode`, async ({ page }) => {
      const pageErrors: string[] = [];
      page.on('pageerror', error => pageErrors.push(error.message));
      await page.emulateMedia({ colorScheme });
      await page.goto('/grassmannian-superradiant-superabsorptive-shg-opa-iodine-lhat-heatpump-paper.html');
      const chart = page.locator('pre.mermaid');
      await chart.evaluate(element => element.scrollIntoView({ block: 'center' }));
      await expect(chart.locator('svg')).toHaveCount(1, { timeout: 15_000 });
      await expect(chart).toHaveCSS('word-break', 'break-word');

      const pump = chart.locator('[id^="flowchart-Pump-"]');
      expect(Number(await pump.locator('rect.label-container').getAttribute('width'))).toBeGreaterThan(400);
      await expect(pump.locator('foreignObject div')).toHaveCSS('word-wrap', 'break-word');
      await expect(pump.locator('foreignObject div')).toHaveCSS('white-space', 'normal');
      const clippedLabels = await chart.locator('foreignObject div').evaluateAll(elements =>
        elements.filter(element => element.scrollWidth > element.clientWidth + 1)
          .map(element => element.textContent));
      expect(clippedLabels).toEqual([]);

      for (const [clusterId, nodeIds] of [
        ['SolarOpt', ['Pump']],
        ['Battery', ['Bat']],
        ['HeatPump', ['OptHP', 'MagHP']],
        ['Heater', ['Heat']],
      ] as const) {
        const title = chart.locator(`[id="${clusterId}"] .cluster-label`);
        const titleBounds = await title.boundingBox();
        if (!titleBounds) throw new Error(`Missing subgraph title: ${clusterId}`);
        for (const nodeId of nodeIds) {
          const nodeBounds = await chart.locator(`[id^="flowchart-${nodeId}-"]`).boundingBox();
          if (!nodeBounds) throw new Error(`Missing Mermaid node: ${nodeId}`);
          expect(nodeBounds.y).toBeGreaterThan(titleBounds.y + titleBounds.height);
        }
      }
      expect(pageErrors).toEqual([]);
    });
  }

  test('sidebar is visible', async ({ page }) => {
    await page.setViewportSize({ width: 1280, height: 900 });
    await page.goto('/');
    const sidebar = page.locator('#sidebar-wrapper');
    await expect(sidebar).toBeVisible();
  });

  test('sidebar Table of Contents links navigate to anchors', async ({ page }) => {
    await page.setViewportSize({ width: 1280, height: 900 });
    await page.goto('/');

    const sidebar = page.locator('#sidebar-wrapper');

    // Click "Sustainable Factory Project" anchor
    const sfpLink = sidebar.locator('a[href="#sustainable-factory-project"]');
    await expect(sfpLink).toBeVisible();
    await sfpLink.click();
    await expect(page).toHaveURL(/#sustainable-factory-project$/);

    // Click "Appendices" anchor
    await page.goto('/');
    const appendicesLink = sidebar.locator('a[href="#appendices"]');
    await expect(appendicesLink).toBeVisible();
    await appendicesLink.click();
    await expect(page).toHaveURL(/#appendices$/);

    // Click "sustainablefactory Software" anchor
    await page.goto('/');
    const softwareLink = sidebar.locator('a[href="#sustainablefactory-software"]');
    await expect(softwareLink).toBeVisible();
    await softwareLink.click();
    await expect(page).toHaveURL(/#sustainablefactory-software$/);
  });

  test('sidebar "Next topic" link navigates to readme.html', async ({ page }) => {
    await page.setViewportSize({ width: 1280, height: 900 });
    await page.goto('/');
    const nextLink = page.locator('#sidebar-wrapper h4:has-text("Next topic") + p a[href="readme.html"]');
    await expect(nextLink).toBeVisible();
    await nextLink.click();
    await expect(page).toHaveURL(/readme\.html$/);
    await expect(page.locator('h1').first()).toBeVisible();
  });

  test('top navbar "next" link navigates to readme.html', async ({ page }) => {
    await page.goto('/');
    const nextLink = page.locator('#navbar-related a[href="readme.html"]');
    await expect(nextLink).toBeVisible();
    await nextLink.click();
    await expect(page).toHaveURL(/readme\.html$/);
  });

  test('top navbar "index" link navigates to genindex.html', async ({ page }) => {
    await page.goto('/');
    const indexLink = page.locator('#navbar-related a[href="genindex.html"]');
    await expect(indexLink).toBeVisible();
    await indexLink.click();
    await expect(page).toHaveURL(/genindex\.html$/);
    await expect(page.locator('h1').first()).toBeVisible();
  });

  test('search form is present and functional', async ({ page }) => {
    await page.goto('/');
    const searchBox = page.locator('#searchbox input[name="q"]');
    await expect(searchBox).toBeVisible();
    await searchBox.fill('process');
    await searchBox.press('Enter');
    await expect(page).toHaveURL(/search\.html/);
  });
});

test.describe('Sphinx Docs - General Index (genindex.html)', () => {
  test('index link is present on index.html and navigates to genindex.html', async ({ page }) => {
    await page.goto('/');
    // sidebar index link
    const sidebarIndexLink = page.locator('#navbar-related a[href="genindex.html"]');
    await expect(sidebarIndexLink).toBeVisible();
    await sidebarIndexLink.click();
    await expect(page).toHaveURL(/genindex\.html$/);
  });

  test('genindex.html loads with Index heading', async ({ page }) => {
    await page.goto('/genindex.html');
    await expect(page).toHaveTitle(/Index.*documentation/i);
    await expect(page.locator('h1#index')).toBeVisible();
    await expect(page.locator('h1#index')).toHaveText('Index');
  });

  test('genindex jumpbox alphabet links are present', async ({ page }) => {
    await page.goto('/genindex.html');
    const jumpbox = page.locator('.genindex-jumpbox');
    await expect(jumpbox).toBeVisible();
    await expect(jumpbox.locator('a[href="#C"]')).toBeVisible();
    await expect(jumpbox.locator('a[href="#R"]')).toBeVisible();
  });

  test('genindex jumpbox letters scroll to section headings', async ({ page }) => {
    await page.goto('/genindex.html');
    await page.locator('.genindex-jumpbox a[href="#C"]').click();
    await expect(page).toHaveURL(/#C$/);
    await expect(page.locator('h2#C')).toBeVisible();

    await page.locator('.genindex-jumpbox a[href="#R"]').click();
    await expect(page).toHaveURL(/#R$/);
    await expect(page.locator('h2#R')).toBeVisible();
  });

  test('genindex entries link to their target pages', async ({ page }) => {
    await page.goto('/genindex.html');

    // "Chats" entry → chats/index.html
    const chatsEntry = page.locator('.genindextable a[href="chats/index.html#index-0"]');
    await expect(chatsEntry).toBeVisible();
    await expect(chatsEntry).toHaveText('Chats');
    await chatsEntry.click();
    await expect(page).toHaveURL(/chats\/index\.html/);

    // "readme" entry → readme.html
    await page.goto('/genindex.html');
    const readmeEntry = page.locator('.genindextable a[href="readme.html#index-0"]');
    await expect(readmeEntry).toBeVisible();
    await expect(readmeEntry).toHaveText('readme');
    await readmeEntry.click();
    await expect(page).toHaveURL(/readme\.html/);
  });
});
