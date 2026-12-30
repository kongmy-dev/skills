# kongmy.dev AI Skills

Central library of reusable AI agent skills for KONGMY Digital Solutions projects.

This repository stores highly reusable, KONGMY Digital Solutions-authored AI skills designed to be consumed by multiple downstream projects.

## Skill Format

All skills in this repository follow the [agentskills.io specification](https://agentskills.io/specification). 

Additionally, we adhere to the best practices enforced by the Anthropic `skill-creator`:
- **"Pushy" Descriptions**: Skills define explicitly when they should trigger using targeted keywords (e.g., `"Use when the user asks about..."`).
- **Progressive Disclosure**: `SKILL.md` is kept lean (under 500 lines). Detailed documentation, prompts, and templates are offloaded to a `references/` directory so agents only load context when required.
- **Explaining the "Why"**: Instructions prioritize explaining the rationale behind rules instead of using rigid `MUST` constraints.
- **Imperative Steps**: Workflows are broken down into clear, actionable steps.

## How to Consume Skills

Downstream projects consume these skills selectively using **git submodules** and **sparse checkout**. This keeps the project working tree clean by only downloading the skills the project actually needs.

Run the following commands in your downstream project root:

```bash
# 1. Add the skills repo as a submodule
git submodule add https://github.com/kongmy-dev/skills.git .agents/shared-skills

# 2. Enable sparse checkout inside the submodule
cd .agents/shared-skills
git sparse-checkout init --cone

# 3. Select only the skills you need
git sparse-checkout set .agents/skills/geo-aeo-seo-optimizer .agents/skills/low-carbon-web-generator

# 4. Return to project root
cd ../..
```

## Commonly Used Skills Reference

While this repository hosts kongmy.dev authored reusable skills, our ecosystem also relies heavily on vendor-specific and third-party skills. To prevent breaking plugin/SDK update cycles, those third-party skills are managed in their respective project repositories.

### KONGMY Digital Solutions Skills

These are custom skills authored by kongmy.dev to standardize workflows across our projects.

| Skill | Source | Location | Notes |
|---|---|---|---|
| `geo-aeo-seo-optimizer` | kongmy.dev | This repo (`.agents/skills/`) | GEO/AEO/SEO optimization |
| `low-carbon-web-generator` | kongmy.dev | This repo (`.agents/skills/`) | Green web development |
| `typescript-bun-standard` | kongmy.dev | This repo (`.agents/skills/`) | Coding standard for TypeScript/Bun projects |
| `swift-macos-standard` | kongmy.dev | This repo (`.agents/skills/`) | Native macOS Swift coding, concurrency, lifecycle and verification |
| `playwright-validation` | kongmy.dev | This repo (`.agents/skills/`) | Headless-browser UI validation — drive the running app, screenshot, verify write round-trips |
| `kmp-development` | kongmy.dev | This repo (`.agents/skills/`) | Kotlin Multiplatform / Compose Multiplatform development |
| `compose-ui-drawing` | kongmy.dev | This repo (`.agents/skills/`) | Compose Canvas UI edit→render→diff loop (Skiko snapshots) |

### Third-Party & Vendor Skills

These skills are provided by external vendors and frameworks, and are typically managed locally within the projects that use them.

| Skill | Vendor | Notes |
|---|---|---|
| `firebase-basics` | Firebase | Official Firebase CLI setup |
| `firebase-crashlytics` | Firebase | Crashlytics SDK setup |
| `integration-android` | PostHog | PostHog analytics for Android |
| `integration-astro-static` | PostHog | PostHog analytics for static Astro |
| `posthog-integration-astro-hybrid` | PostHog | PostHog for hybrid Astro |
| `frontend-design` | Anthropic | Production-grade UI design guidance |
| `web-design-guidelines` | Vercel | Web Interface Guidelines review |
| `skill-creator` | Anthropic | Used for drafting/improving new skills |

#### Frequently used (Laravel Boost)

Bundled with [Laravel Boost](https://github.com/laravel/boost); kept per-project (not hosted here) so they track the Boost/SDK update cycle.

| Skill | Vendor | Notes |
|---|---|---|
| `laravel-best-practices` | Laravel Boost | Laravel framework conventions |
| `inertia-react-development` | Laravel Boost | Inertia.js v3 + React pages/forms/navigation |
| `fortify-development` | Laravel Boost | Laravel Fortify authentication |
| `pest-testing` | Laravel Boost | Pest test suite conventions |
| `tailwindcss-development` | Laravel Boost | Tailwind CSS v4 development |
| `wayfinder-development` | Laravel Boost | Laravel Wayfinder typed routes |
