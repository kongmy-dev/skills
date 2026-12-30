# Verification patterns

Snippets to drop into a harness. All are generic — replace selectors/URLs.

## Write round-trip (the important one)

Never assume a create/edit succeeded. Drive the form, assert the server accepted it,
then reload and assert the data is actually there.

```js
// log every non-GET request + its response status
page.on('request',  r => { if (r.method() !== 'GET') console.log('[req]', r.method(), r.url()); });
page.on('response', r => { if (r.request().method() !== 'GET') console.log('[res]', r.status(), r.url()); });

// ...open the create form, fill it, then submit the *form* directly
await page.fill('#name', 'Round Trip ' + stamp);
await page.$eval('#name', el => el.closest('form').requestSubmit());
await page.waitForTimeout(2000);

// reload the list (with a filter/search if available) and confirm it's present
await page.goto(BASE + '/items?search=' + encodeURIComponent('Round Trip ' + stamp));
const ok = (await page.textContent('body')).includes('Round Trip ' + stamp);
console.log('created & visible:', ok);
```

Interpreting the response status:
- `2xx` / `3xx` → server accepted (a redirect after POST is the normal success path).
- `405 Method Not Allowed` → the route isn't registered for that verb; often a stale
  route cache after adding routes — clear it.
- `419` → CSRF/session token missing or expired.
- `422` → validation failed; the form usually re-renders with errors.
- `500` → server error; read the app log.

## Open a dialog / modal and confirm it rendered

```js
await page.click('button:has-text("New item")');
await page.waitForTimeout(500);
console.log('dialog open:', (await page.locator('[role="dialog"]').count()) > 0);
await page.screenshot({ path: OUT + '/create-dialog.png' });
```

## Confirm a redirect landed where expected

```js
await page.$eval('#name', el => el.closest('form').requestSubmit());
await page.waitForTimeout(2200);
console.log('redirected to builder:', /\/items\/\d+\/edit$/.test(page.url()), page.url());
```

## Re-shoot a single screen fast (parameterized)

Keep one harness that reads the screen list from an env var, so re-verifying one page
after a tweak is a one-liner:

```js
// SHOTS="name:/path,name2:/path2" node reshoot.mjs
const screens = (process.env.SHOTS || '')
    .split(',').filter(Boolean)
    .map(s => { const i = s.indexOf(':'); return [s.slice(0, i), s.slice(i + 1)]; });
```

## Select by value/index for native <select>

`selectOption` dispatches the change event, so controlled React/Vue selects update:

```js
const vals = await page.$$eval('#category option', os => os.map(o => o.value).filter(Boolean));
await page.selectOption('#category', vals[0]);
```

## Confirm you hit the right app (before trusting anything)

```js
const title = await page.title();
if (!title.includes('MyAppName')) console.log('WARNING: wrong service on this port —', title);
```

## Comparing two implementations

Capture each into a sibling folder (`out/a/…`, `out/b/…`) with the *same* screen
names, then view them in pairs. Drive both from data that is at least comparable in
shape so layout/feature differences — not just different rows — are what you see.
