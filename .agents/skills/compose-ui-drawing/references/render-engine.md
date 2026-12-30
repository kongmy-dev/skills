# The headless render engine (knobs, targets, sweeps, limits)

Companion to `SKILL.md`. This is the **engine** the loop runs on: `:shared`'s JVM target +
`PreviewRenderer.kt` (`shared/src/jvmMain/.../preview/`), driven by the `:shared:renderPreviews`
Gradle task. It snapshots `@Preview`-style composables to PNG **headlessly** via the Skiko SOFTWARE
renderer — no Android SDK, no emulator, no window. Read this when you need a knob, a new target, or
hit a rendering limit; `SKILL.md` is the discipline layered on top.

## Render one thing, fast

```bash
cd kmp && ./gradlew :shared:renderPreviews -Ppreview.only=machine
```
PNGs land in `kmp/shared/build/previews/`. Incremental rebuild + render of one preview is ~5s.
**Always** pass `-Ppreview.only=<name>` while iterating — rendering all previews redraws everything
and is slower. Render the full set only for a final sanity sweep.

> Local runs need `NPM_TOKEN=dummy` before the Gradle command (the `:kotlinNpmInstall` transitive
> dep parses the checked-in `.npmrc`), and never combine `clean` with the task in one invocation.
> See CLAUDE.md "Local clean builds".

## Targets

| Name | Kind | Signature pose | What it is |
|------|------|----------------|------------|
| `vault` | stage | `PRESENTING` | `DrawMachineStage(design = VAULT)` — deck machine |
| `holographic` | stage | `SUSPENDED` | `HolographicRevealStage` — light-beam pedestal |
| `machine` | stage | `REVEALED` | `MachineChamberRevealStage` — sci-fi chamber |
| `holographic_beam` / `_pedestal` / `_floor` / `_particles` | stage | `RISING` | **isolated** holo subsystems on black |
| `flippable_card` | static | — | the shared 0→180° `FlippableCard`, revealed |
| `pull_summary` / `purchases` | static | — | terminal grids |

**Isolated previews** render one subsystem on a bare dark background — use them while tuning that
subsystem so neighbouring fog/chrome/particles don't pollute the diff.

## Knobs (all optional `-P` properties)

- `-Ppreview.only=vault,holographic` — render only these (comma-separated). Omit = all.
- `-Ppreview.stages=CHARGING,RISING,SUSPENDED,PRESENTING` — **stage previews only**: snapshot one
  settled key-pose per `DrawVisualStage`. Filenames get an `@STAGE` tag (`machine@RISING.png`).
  This is the **choreography filmstrip**.
- `-Ppreview.frames=0,400,900,1600` — snapshot each preview at these **clock times (ms)**. Filenames
  get an `@Nms` tag. This is for **continuous/ambient** motion.
- `-Ppreview.compare=../temp/reference-frames/<mode>/<frame>.png` — also writes `<name>.cmp.png`, a
  `[mine | ref | diff]` strip (the diff panel is a difference-blend heat map; bright = disagreement).
  Path resolves relative to `kmp/`, or pass an absolute path. Accepts `.png` or `.jpg` references.

Valid stages: `CHARGING · RISING · SUSPENDED · FLIPPING · REVEALED · PRESENTING · EXITING · COMPLETE`
(see `DrawTimeline.kt`). Knobs combine: `-Ppreview.only=vault -Ppreview.stages=RISING,PRESENTING
-Ppreview.frames=0,600` → `vault@RISING@0ms.png`, `vault@RISING@600ms.png`, `vault@PRESENTING@0ms.png`, …

## Which sweep captures which motion — read this once

`ImageComposeScene.render(nanos)` advances the **frame clock**, which drives `Animatable` /
`updateTransition` / `infiniteRepeatable`. It does **NOT** advance `kotlinx.coroutines.delay`. The
real reveal driver (`SequentialCardDraw`) sequences stages with `delay(timeline.…)`, so **the stage
walk does not play out headlessly by jumping the clock.** Therefore:

- **Choreography (stage → stage poses):** feed each stage explicitly with **`preview.stages`**. Each
  frame is that stage's settled pose. The reliable way to review the reveal's shape.
- **Ambient / intra-frame motion** (beam pulse, particle drift, shimmer — anything animating from
  t=0 on the frame clock): sweep **`preview.frames`** on a single stage.
- **Fine transition-curve timing** (the *interpolation between* poses, easing, exact ms): the
  headless snapshot can't reproduce the delay-driven hand-off — **use a device/emulator** for that.
  This engine nails fast key-pose + ambient iteration, not sub-frame curve tuning.

The clock is stepped ~60fps so coroutine-driven `Animatable` chains advance. A **blank** draw usually
means you're effectively at t=0 — sweep a later frame time.

## Before/after compare (baseline diff, no reference needed)

`compare.sh` (in the skill dir) snapshots a baseline so you can eyeball a change against its own
previous state — orthogonal to `-Ppreview.compare` (which diffs against an external reference):

```bash
SKILL=.claude/skills/compose-ui-drawing
$SKILL/compare.sh save machine     # BEFORE editing: snapshot current machine* -> previews/baseline/
# …edit the composable, then re-render…
cd kmp && ./gradlew :shared:renderPreviews -Ppreview.only=machine && cd ..
$SKILL/compare.sh diff machine      # lists same/DIFF/NEW per frame (+ side-by-side PNG if ImageMagick)
```

Use this for a **faithful-refactor baseline**: after restructuring a drawing without intending a
visual change, `diff` must report `same` (or a byte-size within noise) before you start improving —
so later diffs are attributable to your changes, not the move.

## Adding a new preview target

Edit `PreviewRenderer.kt`:
- **Stage preview** (has a `DrawVisualStage`): add to `STAGE_PREVIEWS` — a `StagePreview(width,
  height, signaturePose) { stage -> YourStage(stage = stage, …) }`. Auto-supports `preview.stages`.
- **Static preview** (no stage): add to `STATIC_PREVIEWS` — a `StaticPreview(width, height) { … }`.

Feed sample domain data from `PreviewSamples.kt` (`samplePulledItem()` / `samplePulledItems()` /
`sampleLootbox()` …) so nothing touches Koin/DB — the jvmMain platform actuals are stubs.

## Limitations & gotchas

- **Card art is blank.** Coil `AsyncImage` can't fetch over the network headless — you see the
  gradient placeholder, not real scan art. The gradient IS the fallback, not a bug. Everything
  canvas-drawn (machines, beams, gradients, chrome, text) renders faithfully.
- **`commonMain` only.** The renderer lives on the JVM target and draws `commonMain` composables.
  It can't render anything needing a real Android/iOS platform actual beyond the jvmMain stubs.
- **Dark backdrop is intentional.** Stages render on `#05070D` — additive `BlendMode.Screen` light
  vanishes on white. Don't "fix" it to a light background.
- **Density is 2f** (`ImageComposeScene(density = Density(2f))`) — a preview declared 430×800 dp
  renders at that pixel size already.
- Keep hand-written Kotlin under CLAUDE.md hard rule 6 sizes; `Draw*`/`*Animation*` DSLs are exempt
  but the renderer itself is not.
