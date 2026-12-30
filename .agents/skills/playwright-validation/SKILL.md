---
name: playwright-validation
description: "Validate a web/UI change end-to-end by driving the running app in a headless browser and reading screenshots — not just typecheck or unit tests. Use when confirming a change actually works in the real app, capturing screenshots of affected screens, comparing before/after or two implementations visually, or verifying a create/edit/delete write truly persists. Triggers on: 'screenshot the app', 'verify it works in the UI', 'visual comparison', 'does this render', 'validate the flow', 'check the page', before committing non-trivial frontend changes."
license: MIT
metadata:
  author: kongmy.dev
---

# Playwright UI Validation

## Why this exists

A green typecheck and passing unit tests prove the code *compiles* and that isolated
logic is correct. They do **not** prove that the rendered page looks right, that a
button is wired to the right route, or that a form submission actually reaches the
server and persists. Those failures only surface when you drive the *real running
app*. This skill is the cheap, repeatable way to do that: script a headless browser
to exercise the affected screens, capture full-page screenshots, and assert on real
network responses and reloaded state.

Treat it as the last step before calling a frontend change "done".

## Prerequisites

1. **The app must be running and reachable** at some base URL (a dev server, a local
   production serve, a preview deploy). Confirm it first — a port answering `200`
   does not mean it's *your* app (see Traps below).
2. **A browser binary + a matching driver.** Reuse a cached Chromium if one exists
   (e.g. Playwright's browser cache) instead of downloading one. Install the
   `playwright-core` npm package at the version that matches the cached browser
   revision, and point `executablePath` at the binary. This avoids a large download
   and version-skew crashes.

Discover them rather than assuming:

```bash
# find a cached chromium binary
find "$HOME" -type f -name chrome -path '*chrome-linux*' 2>/dev/null | head
# a browser revision maps to a playwright version; install a close match, e.g.
mkdir -p /tmp/uival && cd /tmp/uival && npm init -y >/dev/null && npm i playwright-core@<ver>
```

## Steps

1. **Write a small harness** (one file) that: launches Chromium at the cached path,
   authenticates once, then loops over a list of `[name, path]` screens — navigating,
   waiting for network-idle, and saving a `fullPage` screenshot per screen. Log the
   final URL and page `<title>` for every shot. See `references/harness.mjs` for a
   ready-to-adapt template; change only the base URL, login selectors, and screen list.

2. **Run it, then READ the screenshots.** The screenshots are the point — open them
   and judge the actual rendered result. When comparing two implementations or a
   before/after, capture both into sibling folders and view them in pairs.

3. **Verify writes, don't assume them.** For any create/edit/delete, drive the form,
   then assert on the **network response status** (2xx/3xx = server accepted) *and*
   reload and confirm the data is actually present. A silent client-side failure or a
   validation bounce looks identical to success unless you check. See
   `references/patterns.md` for the write-round-trip and network-logging patterns.

4. **Diagnose failures from real signals.** Log every non-GET request/response and
   `pageerror`/`console.error`. A `405`, `419`, `422`, or a redirect back to a form
   tells you exactly what failed far faster than guessing.

5. **Keep the harness.** Save it alongside the project or in a scratch dir; re-running
   after each change is a few seconds and catches regressions the type system can't.

## Traps that make "it works" a lie

- **Wrong service on the port.** A `200`/`302` means *something* answered, not your
  app. Verify with the page `<title>` or a known unique string before trusting a run.
- **Stale asset/route/opcache caches.** New backend routes can `405` if the framework
  caches routes in production mode — clear the route cache after adding routes. A UI
  change may not appear until assets are rebuilt or a dev-server hot-file is removed.
- **Silence ≠ success.** If your assertion only checks the happy path, a crash or a
  validation rejection reads as "still fine". Assert the terminal state explicitly.
- **CJS/ESM import.** `playwright-core` is CommonJS: `import pw from '.../index.js';
  const { chromium } = pw;` (a named import throws).

## References

- `references/harness.mjs` — generic login + multi-screen screenshot harness template.
- `references/patterns.md` — write-round-trip verification, network logging, single-screen re-shoot, and interaction (click/fill/submit) snippets.
