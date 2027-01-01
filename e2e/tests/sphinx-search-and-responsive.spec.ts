import { test, expect } from '@playwright/test';

test.describe('Sphinx docs search and responsive behavior', () => {
  const pages = [
    { path: '/', titlePart: /documentation/i },
    { path: '/readme.html', titlePart: /documentation/i },
    { path: '/genindex.html', titlePart: /index/i },
    { path: '/search.html', titlePart: /search/i },
  ];

  for (const p of pages) {
    test(`loads ${p.path}`, async ({ page }) => {
      await page.goto(p.path);
      await expect(page).toHaveTitle(p.titlePart);
      await expect(page.locator('body')).toBeVisible();
    });
  }

  test('search page supports query and shows results container', async ({ page }) => {
    await page.goto('/search.html');

    const queryInput = page.locator('input[name="q"]:visible').first();
    await expect(queryInput).toBeVisible();
    await queryInput.fill('sustainable');
    await queryInput.press('Enter');

    await expect(page).toHaveURL(/search\.html/);
    await expect(page.locator('body')).toContainText(/search|results/i);
  });

  test('native Sphinx search returns results for a fixture term', async ({ page }) => {
    await page.goto('/search.html?q=sustainable');

    const queryInput = page.locator('input[name="q"]:visible').first();
    await expect(queryInput).toHaveValue('sustainable');
    await expect.poll(() => page.evaluate(() => typeof (window as any).Stemmer))
      .toBe('function');
    await expect(page.locator('#search-results li').first()).toBeVisible();
    await expect(page.locator('#search-results')).toContainText('sustainable');
  });

  test('native results show all matching snippets for a document', async ({ page }) => {
    await page.goto('/search.html?q=lignin&check_keywords=yes&area=default');

    const snippetGroups = page.locator('#search-results .search-snippets');
    await expect(snippetGroups.first()).toBeVisible();
    expect(await snippetGroups.first().locator('.context').count()).toBeGreaterThan(1);
  });

  test('search page loads native Sphinx search assets', async ({ page }) => {
    await page.goto('/search.html');

    await expect(page.locator('#native-sphinx-search')).toBeVisible();
    await expect(page.locator('script[src*="searchtools.js"]')).toHaveCount(1);
    await expect(page.locator('script[src*="searchindex.js"]')).toHaveCount(1);
    await expect(page.locator('#native-search-query')).toBeVisible();
    await expect(page.locator('#search-results')).toBeAttached();
    await expect.poll(() => page.evaluate(() => typeof (window as any).Stemmer))
      .toBe('function');
  });

  test('enhanced search is a separate labeled mode and is disabled without backends', async ({ page }) => {
    await page.goto('/search.html');
    await page.evaluate(() => {
      (window as any).DOCINDEX_SEARCH_CONFIG = {
        docindex: { enabled: false },
      };
    });

    await expect(page.locator('#docindex-search')).toBeVisible();
    await expect(page.locator('#docindex-search-title')).toHaveText('DocIndex search');
    await expect(page.locator('script[src*="docindex-search.js"]')).toHaveCount(1);

    const queryInput = page.locator('#docindex-search-query');
    await queryInput.fill('homodyne');
    await queryInput.press('Enter');

    await expect(page.locator('#docindex-search-results')).toContainText(
      'DocIndex search is disabled.'
    );
  });

  test('enhanced search streams typed results into the table and both indexes', async ({ page }) => {
    await page.route('**/search/stream**', async (route) => {
      await route.fulfill({
        status: 200,
        contentType: 'application/x-ndjson',
        body: [
          JSON.stringify({
            id: 'oxirs-1',
            title: 'OxiRS result',
            type: 'sphinx_html',
            url: '/schema.html',
            content_snippet: 'OxiRS content',
          }),
          JSON.stringify({
            id: 'meili-1',
            title: 'Meili result',
            type: 'chat',
            url: '/readme.html',
            content_snippet: 'Meilisearch content',
          }),
        ].join('\n') + '\n',
      });
    });
    await page.goto('/search.html');
    await page.evaluate(() => {
      (window as any).DOCINDEX_SEARCH_CONFIG = {
        docindex: {
          enabled: true,
          index: 'all',
          stream_url: 'http://stream.test/search/stream',
        },
      };
    });
    await page.locator('#docindex-search-query').fill('homodyne');
    await page.locator('#docindex-search-query').press('Enter');

    const results = page.locator('#docindex-search-results');
    const rows = results.locator('tbody tr');
    await expect(rows).toHaveCount(2);
    await expect(rows.nth(0)).toHaveAttribute('id', 'result-oxirs-1');
    await expect(rows.nth(0)).toContainText('OxiRS result');
    await expect(rows.nth(0)).toContainText('sphinx_html');
    await expect(rows.nth(1)).toContainText('Meili result');
    await expect(rows.nth(1)).toContainText('chat');
    await expect(page.locator('#docindex-search-index summary')).toHaveText(
      'Search Result Index (2 results)'
    );
    await expect(
      page.locator('#docindex-search-sidebar-index a[href="#result-meili-1"]')
    ).toBeVisible();

    await page.getByRole('button', { name: 'Type' }).click();
    await expect(rows.nth(0)).toHaveAttribute('id', 'result-meili-1');
  });

  test('DocIndex query parameters populate the field safely', async ({ page }) => {
    const query = '<script>alert("x")</script>';
    await page.goto(`/search.html?docindex_q=${encodeURIComponent(query)}`);

    await expect(page.locator('#docindex-search-query')).toHaveValue(query);
    await expect(page.locator('script')).not.toContainText('alert("x")');
  });

  test('static OxiRS WASM search returns DocIndex results', async ({ page }) => {
    test.setTimeout(120_000);
    const namespace = 'http://westurner.github.io/sustainablefactory/docindex/#';
    const subject = 'http://example.test/doc/sustainable';
    const predicate = (name: string) => `<${namespace}${name}>`;
    const fixture = [
      `<${subject}> ${predicate('id')} "fixture-sustainable" .`,
      `<${subject}> ${predicate('title')} "Sustainable fixture result" .`,
      `<${subject}> ${predicate('content')} "A searchable sustainable example." .`,
      `<${subject}> ${predicate('type')} "sphinx_html" .`,
      `<${subject}> ${predicate('url')} "readme.html" .`,
    ].join('\n');
    await page.context().route('**/docindex-search-test.nt', route => route.fulfill({
      status: 200,
      contentType: 'application/n-triples',
      body: fixture,
    }));
    await page.goto('/search.html');
    await page.evaluate(() => {
      (window as any).DOCINDEX_SEARCH_CONFIG = {
        docindex: {
          enabled: true,
          index: 'all',
          stream_url: '',
          oxirs: {
            enabled: true,
            hdt_enabled: false,
            wasm_module: '_static/oxirs_wasm.js',
            static_data: '/docindex-search-test.nt',
          },
          meilisearch: { enabled: false },
        },
      };
    });
    await page.locator('#docindex-search-query').fill('sustainable');
    await page.locator('#docindex-search-query').press('Enter');

    const results = page.locator('#docindex-search-results');
    const firstResult = results.locator('tbody tr').first();
    await expect(firstResult).toBeVisible({ timeout: 90_000 });
    await expect(firstResult).toHaveAttribute('id', 'result-fixture-sustainable');
    await expect(firstResult).toContainText('Sustainable fixture result');
    await expect(firstResult.locator('td').nth(1)).toHaveText('sphinx_html');
  });

  test('mobile viewport keeps top content reachable', async ({ page }) => {
    await page.setViewportSize({ width: 390, height: 844 });
    await page.goto('/');

    await expect(page.locator('h1').first()).toBeVisible();

    const searchBoxes = page.locator('input[name="q"]');
    await expect(searchBoxes.first()).toBeAttached();
  });

  test('keyboard tab navigation reaches search input', async ({ page }) => {
    await page.goto('/');

    for (let i = 0; i < 10; i += 1) {
      await page.keyboard.press('Tab');
    }

    const active = page.locator(':focus');
    await expect(active).toBeVisible();
  });
});
