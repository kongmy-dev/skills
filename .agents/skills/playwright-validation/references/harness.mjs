// Generic screenshot harness — adapt the CONFIG block, leave the rest.
// Run: node harness.mjs   (requires playwright-core installed nearby)
//
// playwright-core is CommonJS — import the default, then destructure.
import pw from './node_modules/playwright-core/index.js';
const { chromium } = pw;

// ── CONFIG ──────────────────────────────────────────────────────────────────
const CHROME = process.env.CHROME || '/path/to/cached/chrome-linux/chrome';
const BASE = process.env.BASE || 'http://127.0.0.1:8000';
const OUT = process.env.OUT || './shots';
// Screens to capture as [name, path]. Include ids for detail pages.
const SCREENS = [
    ['home', '/'],
    ['dashboard', '/dashboard'],
    // ['item-detail', '/items/1'],
];
// Login: set to null to skip. Adjust selectors to the app's login form.
const LOGIN = {
    path: '/login',
    email: { selector: 'input[name="email"]', value: 'admin@example.test' },
    password: { selector: 'input[name="password"]', value: 'password' },
    submit: 'button[type="submit"]',
};
// ─────────────────────────────────────────────────────────────────────────────

const go = async (page, url) => {
    try {
        await page.goto(url, { waitUntil: 'networkidle', timeout: 20000 });
    } catch {
        try {
            await page.goto(url, { waitUntil: 'load', timeout: 20000 });
        } catch {
            /* leave the page where it is; the shot will show the failure */
        }
    }
    await page.waitForTimeout(1200); // let client-side render settle
};

const browser = await chromium.launch({
    executablePath: CHROME,
    headless: true,
    args: ['--no-sandbox'],
});
const ctx = await browser.newContext({
    viewport: { width: 1440, height: 900 },
    deviceScaleFactor: 1,
});
const page = await ctx.newPage();

// Surface real failure signals rather than guessing later.
page.on('pageerror', (e) => console.log('[pageerror]', String(e).slice(0, 200)));
page.on('console', (m) => {
    if (m.type() === 'error') console.log('[console.error]', m.text().slice(0, 160));
});

if (LOGIN) {
    await go(page, BASE + LOGIN.path);
    await page.fill(LOGIN.email.selector, LOGIN.email.value).catch(() => {});
    await page.fill(LOGIN.password.selector, LOGIN.password.value).catch(() => {});
    await Promise.all([
        page.waitForNavigation({ timeout: 15000 }).catch(() => {}),
        page.click(LOGIN.submit).catch(() => {}),
    ]);
    await page.waitForTimeout(1500);
    console.log('after-login url:', page.url());
}

for (const [name, path] of SCREENS) {
    await go(page, BASE + path);
    await page
        .screenshot({ path: `${OUT}/${name}.png`, fullPage: true })
        .catch((e) => console.log('shot-fail', name, e.message));
    // The title/url are how you confirm you hit the right app + page.
    console.log(`shot ${name} -> ${page.url()} | title="${await page.title().catch(() => '')}"`);
}

await browser.close();
console.log('DONE');
