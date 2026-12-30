---
name: kmp-development
description: Use when building, debugging, migrating, OR architecting Kotlin Multiplatform (KMP) / Compose Multiplatform (CMP) projects — module structure & layering, commonMain constraints, expect/actual, AGP 9 migration, Compose dependency resolution, iOS framework integration & export, DI/state/navigation/persistence architecture, testing strategy, common build failures, and sharing a Kotlin core with web/server via Kotlin/JS `@JsExport` (build ordering, export gates, unforked rules).
---

# Kotlin Multiplatform (KMP) development

Guidance for KMP + Compose Multiplatform projects. Apply the relevant section;
verify versions against the registries (they move fast) before pinning.

**Part A (§1–7)** is build mechanics — making KMP compile and link.
**Part B (§8–14)** is application architecture — making a KMP app maintainable,
testable, and easy to extend. Part B's recommendations assume an **Android + iOS,
100%-Compose-UI** app optimizing for **minimal cross-platform overhead**; where a
real fork exists, the trade-off is noted so you can choose differently.
**Part C (§15–18)** is the Kotlin/JS export lane — sharing the same `:domain`/`:data`
core with a web app and TypeScript server via `@JsExport`, without forking business rules.

## 1. Golden rule: `commonMain` is multiplatform stdlib only

Code in `commonMain` (and any shared source set) compiles for **every** target
including Kotlin/Native. The single most common failure is reaching for JVM-only
APIs that compile fine for Android but break iOS:

| JVM-only (wrong in commonMain) | Multiplatform replacement |
|--------------------------------|---------------------------|
| `String.format(...)` | hand-rolled formatter, or `kotlinx.text` helpers |
| `java.lang.System.currentTimeMillis()` | `kotlin.time.Clock.System.now().toEpochMilliseconds()` |
| `java.util.UUID` | `kotlin.uuid.Uuid` (stdlib) |
| `java.io.File`, `java.util.*` | `kotlinx-io`, `expect/actual`, or platform libs |

For anything genuinely platform-specific, declare `expect` in commonMain and
`actual` in each platform source set. Keep a `commonTest` suite — it runs on
Native too, so it catches this class of regression early.

## 2. Module structure (AGP 9+)

AGP 9 **forbids `kotlin.multiplatform` + `com.android.application` in one module.**
Split into:

- **`shared`** (KMP library): `kotlin.multiplatform` + `com.android.kotlin.multiplatform.library`.
  Configure the Android target *inside* `kotlin { android { … } }` (AGP 8.12+).
  Do **not** use a top-level `android {}` block or the deprecated `androidLibrary {}`.
  No `targetSdk`, no build types, no `BuildConfig` here.
- **`androidApp`** (`com.android.application`): app entry points + manifest only,
  depends on `:shared`. AGP 9 ships **built-in Kotlin** — do NOT apply
  `org.jetbrains.kotlin.android`. Enable Compose with `buildFeatures { compose = true }`
  + the `org.jetbrains.kotlin.plugin.compose` (compose-compiler) plugin.
- **`iosApp`**: Xcode project linking the shared framework.

`BuildConfig.DEBUG` / build-type splits are gone in KMP library modules — inject a
config interface (`AppConfiguration`) implemented in the app module via DI instead.

## 3. Compose Multiplatform dependencies

**Use the `compose.*` DSL inside KMP source sets**, not hardcoded coordinates:

```kotlin
commonMain.dependencies {
    implementation(compose.runtime)
    implementation(compose.foundation)
    implementation(compose.material3)        // independently versioned — let the DSL pick
    implementation(compose.components.resources)
}
```

Why: `compose.material3` (and others) are **decoupled** from the CMP umbrella
version and use Gradle Module Metadata to resolve `androidx.compose.*` on Android
and `org.jetbrains.compose.*` on iOS. Hardcoding `org.jetbrains.compose.material3:material3:<umbrella-version>`
**404s** because that artifact isn't published at the umbrella version.

The `compose.*` DSL only exists **inside KMP source sets**. In a plain Android
module's `dependencies {}` block, use catalog/explicit coordinates instead (the
`ui`-group artifacts *do* publish at the umbrella version and redirect to androidx).

`material-icons-extended` is frozen (~1.7.x, no longer bundled) — pin it explicitly
if used. Same trap, one more instance: the multiplatform `BackHandler`
(`androidx.compose.ui.backhandler`) ships as its **own ui-group artifact** — not
bundled in `compose.ui`, and the `compose.*` DSL has **no accessor** for it — add the
explicit coordinate. Recent CMP marks the `compose.*` accessors deprecated ("specify
dependency directly") but they still work and remain the cleanest decoupled-version path.

## 4. iOS framework integration

- `iosMain` exposes an entry point: `fun MainViewController() = ComposeUIViewController { App() }`.
- Framework `baseName` must match the Swift `import` (e.g. `baseName = "ComposeApp"`).
- Modern target set: **`iosArm64` + `iosSimulatorArm64`**. Drop `iosX64`
  (Intel simulator) — current CMP/Coil/etc. no longer publish iosX64 artifacts.
- The Xcode project builds the framework via a build phase running
  `./gradlew :shared:embedAndSignAppleFrameworkForXcode`.
- Swift hosts it with `UIViewControllerRepresentable`. Make Koin `initKoin`
  idempotent — the hosting controller can be recreated.

## 5. Serialization

`@Serializable` classes need every field serializable. Stdlib range/time/etc. types
often lack a serializer — supply a small `KSerializer` (surrogate pattern) and apply
it with `@Serializable(with = MySerializer::class)` on the property.

## 6. Diagnosing build failures (read the message precisely)

- **"Could not find org.jetbrains.compose.X:X:<v>"** → you hardcoded a decoupled
  artifact; switch that dep to the `compose.*` DSL.
- **"KMP Dependencies Resolution Failure … Unresolved platforms: [iosX64]"** → a dep
  dropped iosX64; remove the `iosX64()` target.
- **"Unresolved reference 'System'/'format'"** in commonMain → JVM-only API; replace.
- **Config-cache serialization error citing a resolve failure** → it's downstream of
  a real dependency resolution failure; fix that first.
- Run a cheap `:shared:compileAndroidMain` or `:<module>:help` to validate config
  before a full `assemble`.

**The cross-platform compile gate (no Mac required).** `compileAndroidMain` compiles
only the JVM/Android view and will happily pass on Android-only APIs that have leaked
into `commonMain` — `Bundle.getString`, JVM-only Koin `GlobalContext`, `java.*`, etc.
Kotlin/Native **klib (frontend) compilation runs on any host** (only final *linking*
needs macOS), so `:shared:compileKotlinIosSimulatorArm64` is your real cross-platform
gate and catches these without an Apple machine. Make it part of the standing loop:
`compileAndroidMain` + `compileKotlinIosSimulatorArm64` + host tests. Symptom of a
skipped gate: code "builds" for months, then explodes the first time someone opens
Xcode.

**Running `commonTest` off a Mac.** In an AGP-9 `com.android.kotlin.multiplatform.library`
module, JVM host tests are **off by default** — `commonTest` then only runs on the
native targets (needs macOS) and `:shared:testDebugUnitTest` warns
"android host tests are not enabled". Add `withHostTest {}` to the `android { }` block;
`commonTest` then runs on the JVM via `:shared:testAndroidHostTest` on any host. Put
JVM-only test tooling (Konsist) in the `androidHostTest` source set — never `commonTest`
(it compiles for Native and breaks the iOS build). Note `:shared:allTests` aggregates
the iOS-simulator test *run*, so it still needs macOS — don't use it as a CI gate on
Windows/Linux.

## 7. Version selection

Confirm versions actually exist before pinning (check Maven Central / google maven
metadata). Watch tight couplings: compose-compiler == Kotlin version; some tools
(e.g. SKIE) lag Kotlin by several releases and can block a Kotlin bump — drop or
pin them deliberately and document why. Keep the *build-script* classpath's Kotlin
aligned with the runtime Kotlin (declare the Kotlin Gradle plugin version once in the
catalog, reference it from both) so build logic doesn't drift onto a different compiler.

---

# Part B — Application architecture

## 8. Module strategy: layer modules, not feature modules (and the iOS export tax)

The KMP module cost model is **not** the plain-Android one. Each Gradle module
adds a full source-set tree (commonMain/androidMain/iosMain), target declarations,
and DI wiring — *and only the umbrella module exports the iOS framework*. So the
Android instinct of "a module per feature" misfires: features multiply and churn,
each one re-paying the tax. **Split by layer (few, stable), not by feature.**

Recommended greenfield layout (maturity-per-overhead optimum for KMP):

```text
:domain    pure Kotlin — models, repository INTERFACES, use cases.
           NO Compose, Ktor, Android, SQLDelight, or DI runtime. Compiles fast,
           tests instantly. Splitting it out makes the layer firewall compile-time:
           a use case physically cannot import Compose if it isn't a dependency.
:data      repository IMPLS, Ktor remote, SQLDelight, DTO↔domain mappers. -> :domain
:design    theme tokens, motion, foundation components. Compose only, no features.
:shared    umbrella: Compose screens, ViewModels, navigation, DI composition root,
           and iOS MainViewController(). -> :domain, :data, :design
:androidApp / iosApp   thin hosts.
```

**The export tax — and why it's near-zero for a 100%-Compose app.** A multi-module
KMP framework only needs to `export(project(":x"))` (and depend via `api`, not
`implementation`) for modules whose **types appear in the public Swift/Obj-C API**.
If iOS hosts *only* the Compose UI via `MainViewController()` and never touches a
Kotlin domain type in Swift, the exported surface is just the entry point — so the
layered split costs **almost nothing** at the iOS boundary. You get the compile-time
firewall for free. The tax only appears if you build native SwiftUI screens that
consume Kotlin types; then keep that exported surface deliberately small.

When to deviate: add **feature modules** only when multiple teams need ownership
boundaries (the tax buys parallel work then). Collapse to a **single `:shared`
module + Konsist** (§13) if the team is solo and even layer modules feel heavy —
you lose the compile-time firewall but keep package-level discipline.

**Migration gotcha — cross-module smart casts.** Moving models into their own module
breaks Kotlin smart-casting of their **public** properties: `if (x.prop != null) { use(x.prop) }`
compiles when `x` is same-module but **fails once the type lives in another module**
("smart cast impossible … declared in a different module") — the compiler can't assume
the getter is stable across the boundary. Fix with a local capture
(`val p = x.prop; if (p != null) …` or `x.prop?.let { … }`). Expect a handful of these
the first time you extract a `:domain` module; they're compile errors, so the build
catches them all.

## 9. Dependency direction (the firewall)

```text
:androidApp/:iosApp -> :shared -> {:domain, :data, :design}
:data -> :domain
:design -> (Compose only)
:domain -> nothing app-specific
```

Forbidden: `:domain` importing Compose/Ktor/SQLDelight/Android/iOS; `:data`
importing Compose or UI; screens importing concrete repos or mock data; anything
in `commonMain` importing `java.*`. Module boundaries enforce the cross-layer rules
at compile time; **Konsist (§13) enforces the intra-module package rules** the
compiler can't see.

## 10. DI structure (Koin)

One Koin module **per layer**, each **defined in the layer it configures** —
`:data`'s bindings live in `:data`'s own `di/DataModule.kt`, not centralized — and
assembled by `appModule` in `:shared` via `includes(...)`:

```text
dataModule        bind domain repo interfaces -> data impls; HttpClient; SqlDriver
useCaseModule     factory { } per use case
viewModelModule   viewModelOf(::XViewModel)   // koin-compose-viewmodel
designModule      (usually none — theme is static)
appModule         includes the above + platformModule()
```

- Bind **interfaces to impls**: `single<MarketplaceRepository> { MarketplaceRepositoryImpl(get()) }`.
- Bind a network seam's variants (**Mock / Ktor / Switchable**) as **separate
  definitions** so a test overrides one binding without replacing the whole seam;
  DB-coupled bindings stay in `platformModule()`.
- ViewModels via the Koin ViewModel DSL; collect in Compose with `koinViewModel()`.
- `expect fun platformModule()` for SqlDriver factory, dispatchers, platform config.
- `initKoin` must be **idempotent** — the iOS hosting controller can be recreated.
- Koin is runtime DI (no compile-time wiring check). If you want build-time safety
  later, evaluate Metro / kotlin-inject-anvil — but verify KSP support for your
  Kotlin version first (SKIE-class version risk).

## 11. State & presentation

- `androidx.lifecycle.ViewModel` is **multiplatform** (lifecycle 2.8+) — use it in
  `commonMain`; no `expect/actual` needed.
- One `@Immutable` `UiState` data class per screen; expose `StateFlow`; collect with
  `collectAsStateWithLifecycle()`. Events = public VM methods named after user
  actions. One-off effects (navigation, snackbar, haptics) via `Channel`/`SharedFlow`
  **only when needed** — don't add an effect channel preemptively.
- **Inject `CoroutineDispatcher`** (or a `DispatcherProvider`) into repos/use
  cases/VMs. Never hardcode `Dispatchers.IO`/`Default` — it makes coroutine tests
  non-deterministic. Production binds real dispatchers via DI; tests inject a
  `TestDispatcher`.
- ViewModels depend on **use cases**; use cases depend on **repository interfaces**;
  repos own data-source choice. A screen never knows if data is mock/local/remote.
  Add a use case only where real logic lives (validation, orchestration, business
  rules) — a thin `getX()` pass-through can call the repo interface directly.
- **The network seam (highest-leverage seam in the app):** define ONE `XxxApi`
  interface in `:data` for the remote backend and keep the mock **only** behind it —
  never scattered through repos or screens. Go-live is then a one-binding swap
  (`MockXxxApi` → `KtorXxxApi`); a JS target adds a `fetch`-based impl of the same
  interface (§18).

## 12. Navigation, persistence, resources

**Navigation — Compose Navigation (multiplatform), type-safe routes.**
`org.jetbrains.androidx.navigation:navigation-compose`. Define routes as
`@Serializable` classes/objects (type-safe API, nav 2.8+); host the `NavHost` in
`:shared`. **Pass IDs in routes, never whole domain objects.** Scope a ViewModel per
destination with `koinViewModel()`. (Alternatives if you outgrow it: Decompose for
fully testable, Compose-decoupled navigation; Voyager for a lighter ScreenModel
approach. Both are larger commitments — Compose Nav is the low-overhead default.)

**Persistence — SQLDelight, local-source-of-truth (offline-first).**
`.sq` files in a `sqldelight` source set under `commonMain`. `expect`/`actual`
`SqlDriver` factory (`AndroidSqliteDriver` / `NativeSqliteDriver`). Pattern: the DB
is the source of truth — remote writes **into** the DB, UI **observes DB Flows**
(`.asFlow().mapToList(dispatcher)`); map generated row types ↔ domain models in
`:data`. `:domain` stays persistence-agnostic (interfaces return domain types/Flows).
Use `multiplatform-settings` or DataStore-multiplatform for key-value prefs, not
SQLDelight. Retrofitting offline-first into a remote-first layer is expensive — do
it at greenfield if the product is data-centric.

**Resources — `compose.components.resources`.** Assets under
`commonMain/composeResources/` (`drawable/`, `font/`, `values/strings.xml`),
accessed via the generated `Res` (`Res.drawable.x`, `Font(Res.font.x)`,
`stringResource(Res.string.x)`). This is the cross-platform path — don't use
Android `R`. Configure the generated `Res` package explicitly
(`compose.resources { packageOfResClass = … }`) so refactors don't move it.

**Localization.** Locale variants are sibling folders (`values-zh/strings.xml`, …).
CMP follows the *system* locale by default — **in-app language switching needs an
explicit locale override** (a `setAppLanguage()`-style hook + recomposition); build
it early if the product is multilingual. Keep display strings out of `:domain`:
enums and domain types carry no labels; map them to `Res.string.*` in a UI-layer
`DisplayLabels`.

**Images — Coil 3** is the multiplatform default loader (network via your Ktor
client engine).

## 13. Testing strategy (the pyramid)

- **Domain / use cases → `commonTest`.** Pure, fast, runs on **every** target
  (catches JVM-only-API regressions for free, per §1). Use **fakes** implementing
  the domain repo interfaces, not a mocking library — KMP mocking (Mokkery) works
  but fakes are simpler and run everywhere.
- **Flows → Turbine** (`app.cash.turbine`, multiplatform). **Coroutines →**
  `kotlinx-coroutines-test` `runTest` + injected `TestDispatcher` (§11).
- **Architecture rules → Konsist** — but Konsist is **JVM-only**, so its tests live
  in `androidUnitTest`/`jvmTest`, **not** `commonTest` (which compiles for Native and
  will break the iOS build). Assert: domain imports no Compose/Ktor/Android; screens
  import no concrete repos. Write these to **pass against current code first** so they
  act as a regression net, not a target. Konsist can enforce **any statable
  convention**, not just imports — file-size budgets, DI-bindings-live-in-their-layer,
  naming. If a rule matters enough to write in CLAUDE.md, make it a Konsist test.
- **Compose UI → `runComposeUiTest`** in `commonTest`, driven by stable test tags
  (a `TestTags` object). Don't pixel-test animations (shimmer/sparkle) — test state
  transitions in pure Kotlin instead.
- Fast validation loop: `:shared:compileAndroidMain` then `:shared:allTests`; full
  `assemble` only when packaging.

## 14. iOS interop ergonomics (keep the boundary thin = minimal overhead)

The cheapest cross-platform boundary is the smallest one. For a 100%-Compose app:

- **Keep the Swift boundary at `MainViewController()`.** Don't push Kotlin `Flow`,
  `suspend` funcs, or sealed hierarchies across to Swift — let Compose consume them
  *inside* `:shared`. This is the main reason a layered split stays overhead-free.
- If you *must* expose Kotlin to Swift: `suspend` → Swift completion handler/`async`;
  **`Flow` does not bridge natively** (needs SKIE → `AsyncSequence`/Combine, and SKIE
  lags Kotlin versions — may be unavailable on the newest Kotlin); sealed classes map
  to plain Obj-C classes (no Swift `enum` exhaustiveness without SKIE). Treat every
  such export as ongoing interop cost.
- Framework: `isStatic = true` is the simpler default; `baseName` must match the
  Swift `import`. Re-export transitive modules only as needed (§8).

---

# Part C — Kotlin/JS export lane (sharing the core with web/server)

Applies when a **web app (and/or TS server) must enforce the same business rules**
as mobile. If there is no web surface — backend API + mobile app only — skip this
lane: an API has minimal rule overlap with a mobile client (mobile is just another
client); consume a generated API client instead and let the server own its rules.

## 15. Choosing the web rendering path

Two Kotlin-renders-the-web options exist and both usually lose for browsable,
linkable products:

- **Compose-on-canvas (`wasmJs`)** — 100% UI reuse but ships a multi-MB canvas with
  no DOM, SEO, or accessibility. Fits internal tools/games, not marketplaces or
  content sites.
- **Compose HTML** (DOM DSL) — low upstream investment; a poor bet for a
  React-proficient team.

The durable pattern: **Compose for mobile, React (or any JS framework) for the web
UI, and share `:domain` + `:data` as a JS library** via `@JsExport`.

## 16. The `:core` facade module

A separate `js(IR)` library module exporting a **deliberate facade**, not the whole
domain — `@JsExport` on a small surface — emitting an npm package (JS + generated
`.d.ts`) into the JS workspace (e.g. `packages/core-kt`).

Boundary constraints (§14's Swift-interop story, JS edition):

- **`suspend` doesn't cross** — wrap in a `Promise` (`promise {}` from a facade
  `CoroutineScope`); **`Flow` doesn't cross** — expose snapshot calls or callbacks.
- **`Long` degrades** (JS has no 64-bit int) — use `Int`, `Double`, or `String` in
  exported signatures.
- Default args, sealed-class exhaustiveness, and rich collections lose fidelity in
  the generated `.d.ts` — keep exported types simple; rich types stay internal.
- `kotlin-js-store/` at the Gradle root is the Kotlin/JS **lockfile** — commit it,
  don't delete it.

## 17. Build ordering & the export gate

The Gradle output is an **input** to the JS package manager, so ordering is the
keystone: Gradle builds `:core` **before** anything in the JS workspace
installs/builds — ordered root scripts locally, a `needs:`-gated two-lane pipeline
in CI (Gradle lane → JS lane).

The **export gate** — JS tests that import the *built* package and assert exported
shape + behavior — is typically the **only** test of the Kotlin↔JS boundary. Make it
a required CI check, exactly like §6's `compileKotlinIosSimulatorArm64` gate for iOS.

## 18. Keeping rules unforked

The point of the lane is ONE implementation of the rules. Guard it:

- **Every server/web data source delegates rule execution to the exported Kotlin** —
  storage may differ (Postgres vs in-memory), the rules object may not.
- Add a **scanner test in the TS workspace** banning rule-shaped code (RNG calls,
  weight/rarity tables, comparator shuffles, hardcoded thresholds) outside the core —
  a cheap tripwire that turns "rules live in Kotlin" from convention into CI.
- **Rich wire pattern:** serve `@Serializable` domain JSON from a wire facade so a
  browser `fetch` impl of the §11 network seam rehydrates real domain types; thin
  clients (admin panels) keep consuming flat DTOs from the ordinary API contract.
  Two wire shapes, one rules engine.
- **SQLDelight on JS** (sql.js `WebWorkerDriver`) is the least mature driver lane —
  keeping the web app API-direct (driver factory throws) is a legitimate steady
  state until offline-web is a funded requirement.
