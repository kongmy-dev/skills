---
name: compose-ui-drawing
description: Use when drawing, iterating on, or precisely matching Compose Multiplatform Canvas UI in commonMain — reveal/animation stages, cards, summaries, or any @Preview composable (gradients, glows, canvas art, pedestals/beams/particles, sci-fi metal). A headless edit→render→diff loop that snapshots to PNG via Skiko (no emulator/device) so you SEE each change fast, plus the discipline to converge onto a REFERENCE image/frame — one subsystem, one variable, read the diff. Triggers on "match this frame/reference", "make the drawing precise", "canvas/gradient/glow/metal looks off", "looks childish/vector-y/like clipart", "iterate on the draw animation", "tweak the reveal art", "see the result fast", or any "get this Compose drawing to look like <image>". Route by need — render knobs → references/render-engine.md; getting a reference → references/locating-references.md; compositing pass order/LightRig/grade → references/layer-stack.md; beams/blooms/bursts/neon → references/light-effects.md; metal/plates/pseudo-3D → references/materials.md; fog/motes/depth/reflections → references/atmosphere.md; "why does it look childish" diagnosis → references/failure-catalog.md; fly-through/tunnel/self-similar looping scene + pixel-probe measurement → references/flythrough-tunnels.md.
---

# Compose UI drawing — headless render + precise reference-match loop

Edit a `commonMain` Compose **Canvas** composable, render it to PNG **headlessly**, look, adjust,
repeat. You verify by rendering and looking at a `[mine | ref | diff]` strip, **never by guessing**.
**One subsystem, one variable, per iteration.**

## Route to the right reference file FIRST

| You need | Read |
|---|---|
| Render targets, `-Ppreview.only/stages/frames/compare`, sweeps, adding a target | `references/render-engine.md` |
| Extract a frame from video, rasterize an SVG, layer-separate, region-score | `references/locating-references.md` |
| **Pass order** (what to draw in what order), LightRig, notan matching, global grade | `references/layer-stack.md` |
| A **light** effect: beam, bloom, burst, neon/LED, scanline, god rays | `references/light-effects.md` |
| A **surface**: metal, plates/armor, pseudo-3D `face()` quads, backdrops | `references/materials.md` |
| **Integration**: fog, motes, FBM noise, depth planes, light wrap, reflections, motion | `references/atmosphere.md` |
| "It looks childish / vector-y / pasted" — diagnose which tell | `references/failure-catalog.md` |
| A **fly-through / self-similar tunnel** (camera through repeating environment), or you need **pixel probes** (measure ladders/motion/lanes/values from the reference) | `references/flythrough-tunnels.md` |
| Worked convergence examples (holo beam, machine door, 2026-07 review) | `references/case-studies.md` |

The one-sentence version of all of them: **light has no edges; geometry has no outlines; build
the receiver before the light; jitter ≥3 parameters per organic element; and finish every scene
with atmosphere + a global grade** — the stack order lives in `layer-stack.md`.

## Setup facts (map these to your project)
Pin down these facts for your codebase before the loop — the examples show one common shape:
- **Gradle root** — where `./gradlew` runs (e.g. a `kmp/` module; prefix with any env your build
  needs). **Reference frames** — where target images/frames live (e.g.
  `temp/reference-frames/<mode>/frame_NNN.{png,jpg}`); source clips (e.g. `temp/<mode>.mp4`).
- **Renderer** — the JVM/Skiko preview renderer that snapshots composables to PNG with no
  emulator (e.g. `shared/src/jvmMain/.../preview/PreviewRenderer.kt`). Output dir (e.g.
  `shared/build/previews/`).
- Each drawing subsystem owns one file and (often) an **isolated preview** that strips neighbour
  noise so you can iterate on it alone (e.g. `HoloBeam`→`holographic_beam`,
  `HoloPedestal`→`holographic_pedestal`, full stage→`holographic`).

## The loop (repeat until acceptance)
1. **Look at the target.** Read the reference frame(s). Decompose the image into subsystems that
   map to source files, and each subsystem into layer-stack passes (`layer-stack.md`): additive
   light vs solid geometry vs atmosphere. Name the ONE discrepancy you'll fix.
2. **Notan check when far from the ref:** blur mine + ref to ~8px and compare value masses
   (command in `layer-stack.md`). If the masses don't match, fix masses before any detail.
   **Measure before you nudge:** whenever a NUMBER can decide the question — a feature position,
   scale ladder, motion rate, lane extent, core width, region luminance — pixel-probe the
   reference first (`flythrough-tunnels.md` §1) instead of iterating by eye. The 2026-07 draw
   corridor spent 5 stalled iterations on "too dense" that one scanline probe settled; and
   re-measure a recorded gap before re-fixing it — one gap note had the sign backwards.
3. **Pick ONE subsystem + ONE variable.** Never fix several things in a single edit.
4. **Edit** the `commonMain` composable.
5. **Render + auto-compare in one call:**
   ```bash
   # from your Gradle root; adapt the task + property names to your render setup
   cd <gradle-root> && ./gradlew :<module>:renderPreviews \
     -Ppreview.only=<name> -Ppreview.stages=<STAGE> -Ppreview.frames=<ms> \
     -Ppreview.compare=../temp/reference-frames/<mode>/<frame>.png
   ```
   Prefer the **isolated preview** for the subsystem you're editing.
6. **Read `build/previews/<name>.cmp.png`** — the `[mine | ref | diff]` strip. The **diff panel**
   localizes the mismatch (bright = disagreement). Ignore known noise: UI chrome, random particle
   positions, whole-frame framing offset. If the result reads "childish", diagnose against
   `failure-catalog.md` rather than guessing.
7. **Adjust and repeat.** Change one variable; re-render; re-read the diff. Stop when it converges.

## Loop engineering — many small nudges, pinned targets

Convergence quality is set by iteration COUNT and TARGET STABILITY, not by how good each
individual edit is. Four sessions of history: the passes that failed made 2-4 large edits and
declared victory; drawing work converges by nudging.

- **Pin the expectation FIRST.** Before iteration 1, extract and crop the exact reference
  frames/regions you are matching (from `temp/<mode>.mp4` or `temp/reference-frames/`), save
  them under a work dir, and keep them FIXED for the whole loop — every iteration compares
  against the same anchor crops. Re-choosing references mid-loop hides non-convergence.
- **Budget 8-15 iterations per subsystem.** One variable each; a render is ~30s, so iterations
  are cheap and small. If you "finished" in under ~5 iterations, you almost certainly
  under-verified — go find the next discrepancy; there is one.
- **Your "still differs" list IS your remaining iterations.** The fifth 2026-07 pass stopped at
  4 of a 10-step ladder with an honest gap list — and every listed gap was precisely one of the
  un-run ladder steps. An honest gap list does not excuse stopping; while the list is non-empty
  and the budget isn't spent, the next iteration is the first item on the list.
- **Every iteration ends with a visual pass**: render → crop the changed region at 2× → place
  it beside the pinned ref crop → write ONE sentence naming the biggest remaining discrepancy.
  That sentence is the next iteration's task. No sentence = you didn't look.
- **Trajectory log.** Keep numbered snapshots (`iter03_seams.png`) and stitch a
  `[iter … | ref]` filmstrip at the end — it makes convergence (or stall) visible at a glance,
  and the reviewer will ask for it.
- **Stall rule — two escalation levels.** If the same discrepancy survives 3 consecutive
  iterations, stop nudging parameters — the approach is wrong at a structural level (wrong
  primitive, wrong layer order, wrong data model); step back and re-read the relevant recipe.
  If it STILL survives after the structural re-read, change the **data model or measurement
  domain**: per-surface paths → cross-surface 3D polylines, static frame fits → motion probes,
  eyeballed density → counted octaves. Both 2026-07 draw-corridor breakthroughs (the
  corner-spanning bracket motif; glide-not-rush camera speed) came from a domain switch, never
  from a better nudge (`flythrough-tunnels.md` §6).

## A reference video → beats → stages
A clip is a whole **arc**. Decompose it into *beats* (e.g. door closed·charging → opening →
materializing → settled), map each beat to a `DrawVisualStage`, and match each stage to *its* beat
frame — a pose's look depends on the frame time (an "ignition needle" is early CHARGING ~400 ms, not
grown-late ~1200 ms; a card "materializing on the dais" is small+low at RISING, not the hero pose).
Compare like beats, and validate across the whole sweep, not one frame.

## Temporal scene matching — turn the clip into a playable scene

Still-frame convergence is necessary but not sufficient. A scene can match every selected PNG and
still feel synthetic when the camera, prop, light, or audio moves on the wrong beat. Before editing
any animation derived from a video, make a **scene score**. This is mandatory for the vault,
holographic, machine, and draw stages, and for any future video-derived animation.

### 1. Pin the fidelity contract before choosing frames

Write this down in the iteration log before rendering:

| Field | Record |
|---|---|
| Source segment | clip filename, start/end timestamp, FPS, and the exact source frames in scope |
| Intentional differences | app chrome, branding, card data, safe-area crop, interaction, and any source overlay to ignore |
| Timing policy | source-time faithful, or compressed; if compressed, state the ratio and preserve beat ordering/relative holds |
| Output framing | target viewport, crop/landmarks used to align the reference, and whether comparison excludes chrome |
| Completion evidence | source/reference contact sheet, mine contact sheet, exact landmark crops, and device/emulator recording if choreography uses `delay` |

Do not silently use a social-video intro/outro, a reference's unrelated UI, or an AI-rendered card as
the target. The implementation must reproduce the declared segment, not an ambiguous whole clip.

### 2. Build a timecoded scene score, not only a list of stages

For each decisive landmark (usually 8–16 per reveal), record a row before implementation:

| Source time / frame | App time | Beat + stage | Camera | Subject | Occlusion | Light / audio |
|---|---|---|---|---|---|---|
| `01.23s / f037` | `01.23s` | door ignition / CHARGING | centre, 1.00× | hidden | door in front | red seams begin, motor tick |

`Camera` includes centre, scale/dolly, and any pitch/yaw/roll. `Subject` includes its x/y position,
scale, rotationX/Y/Z, and visible face. `Occlusion` names what is behind/through/in front of it.
`Light / audio` names the emitter, its receiver surfaces, exposure flash, sound/haptic cue, and
whether the effect is still settling. Use source frames from the ledger as the only comparison
anchors for the iteration.

### 3. Drive each arc from one scene clock

`DrawVisualStage` is a useful semantic/UI state; it is **not** a sufficient continuous timeline.
Effects that span stages (a corridor rush, door motor, camera dolly, burst, scan, or audio envelope)
must read a single per-card scene time/progress or an explicit time interval. A stage transition must
never accidentally cancel a still-required `LaunchedEffect(stage)` / `Animatable`.

- Give every one-shot a stable `sceneId` and explicit reset point. Do not restart it merely because
  a parent recomposes or a UI stage changes.
- For a gesture gate, define a **safe hold pose**: which effects complete and settle, which ambient
  layers continue slowly, and which effects must stop. An indefinite wait must not leave a burst,
  beam, or motor frozen mid-event.
- A deliberately shortened version may remap source time to app time, but may not reorder beats or
  delete the anticipation/settle that makes the motion readable. Re-cut or document audio if its
  landmarks no longer align.
- Prefer injecting/recording a testable clock for choreography. If production sequencing still uses
  `delay`, headless stage snapshots cannot prove the hand-off: capture real playback on a device or
  emulator before declaring the timing correct.

**Regression check:** for every clock-driven effect, cross a stage boundary at least once and verify
its position, velocity, and visibility on both sides. A moving tunnel that freezes when CHARGING ends,
or a burst that restarts while waiting for a swipe, fails this check even if either static pose looks
good.

### 4. Specify camera, depth, and contact before micro-detail

Build a camera/subject rig at the scene-score landmarks before refining Canvas texture:

- Treat the stage as three depth planes: background/receiver, subject, and foreground occluder.
  State the draw order and masks at each beat. A mount, slot lip, sleeve edge, or door that should
  cover the prop must be a foreground pass, not art painted permanently behind it.
- A card or slab is a physical prop, not only a `rotationY` face swap: track its pitch, yaw, roll,
  transform origin, camera distance, edge thickness, cast shadow, and pose-driven specular/rim light.
- Apply camera dolly/scale and parallax consistently to the scene's depth planes. Do not fake a
  source camera move by independently scaling unrelated particles and props.
- Event light must affect receivers and the subject in the same scene-clock interval: floor pool,
  wall wash, light wrap, reflection, then global exposure/grade. The event is not complete until its
  neighbours react.

Fix order is always: camera/framing → silhouette + depth/occlusion → value masses → material/light
interaction → atmosphere → particle/detail polish. More greebles cannot repair a wrong camera or a
floating subject.

### 5. Validate motion as motion

The existing `cmp.png`, notan, 2× crop, and numeric material gates still apply at every landmark.
Add this temporal evidence before a PASS:

1. Render/extract aligned frames at every scene-score landmark, with the same crop and chrome policy.
2. Make `[source contact sheet | mine contact sheet]` at 5–10 fps for the entire declared segment.
3. Inspect the device/emulator recording at normal speed and 0.5× speed when the scene has
   `delay`, gestures, audio, camera motion, or sequential `Animatable` chains.
4. Record the observed time/frame for each landmark. Target within three source frames (or 100 ms,
   whichever is looser) unless intentional compression is documented in the fidelity contract.
5. Verify continuity around every stage boundary: no frozen travel, pop-in opacity, duplicated
   one-shot, reset particle field, discontinuous camera, or light whose receiver changes on a
   different beat.

### Current four-mode focus

- **Vault:** isolate the actual reveal segment from source UI; score the beam ignition, slab emergence,
  flip, and offer hand-off. The beam must reveal/occlude the slab during a motor-like rise, not merely
  fade a card in.
- **Holographic:** retain the strong scan match, then score slab pitch/yaw/roll, beam-driven light
  wrap, pedestal contact/shadow, and camera drift; the physical slab must react to light as it moves.
- **Machine:** score the closed-door hold, trace charge, door travel, interior flood, mount rise,
  hero settle, and audio landmarks separately. Split the mount into rear/front occlusion passes.
- **Draw:** score the complete cyan corridor run before the gold burst, then the burst, sleeve resolve,
  gesture hold, and pull. The corridor phase must continue for its declared source interval across
  any semantic-stage transition; physical wall/floor depth takes priority over extra burst detail.

## Building a complex subject: decompose into paint LAYERS, one file each
A dense subject (an armored vault door, a machined pedestal) converges fastest when split **back-to-
front into layer files** with a thin orchestrator:
- e.g. door = `DoorBase` (body/carbon) → `DoorArmor` (bevel-plate lattice) → `DoorHardware`
  (hinges/wheel/bolts) → `DoorGlow` (red seams), plus `DrawChamberDoor` owning only the clip + layer
  order, and a `*Shared` file for primitives reused by sibling subsystems.
- **Why:** each iteration edits exactly one file, so the diff is attributable; and the layer-stack
  pass order (additive glow last, on top of lit metal) falls out of the file order.
- **Faithful-refactor baseline (iteration 0):** if you restructure before improving, render and
  confirm **pixel-identical first** (byte-size ≈ same, or `compare.sh diff` reports `same`). Verify
  the move is a no-op, *then* start changing the look.
- **One shared coordinate frame across layers** pays compounding dividends: express every layer in
  the same normalized space (e.g. `leftEdge + nx*halfW`, `ny*h`) and a later layer (the red seams)
  can trace an earlier layer's plate joints *for free*.
- **Let the clip carve structure.** Tile a full rectangular field and let an existing clip path (the
  jagged door seam) cut the interlocking edge — cheaper and more organic than hand-placing edges.

## Design rules — do not violate
- `commonMain` = **multiplatform stdlib only** (`kotlin.math`, `kotlin.time.Clock`). No `java.*`.
- **Additive light uses `BlendMode.Screen`.** The reveal stage is intentionally dark — Screen light
  vanishes on white, so never "fix" the backdrop to light. Occlusion is fine: a light column *behind*
  an opaque card reads as the card rising *out of* the light.
- **Decouple the right variables.** Beam *brightness* ≠ beam *width* (a thin beam can still be
  brilliant). Conflating independent qualities makes some reference looks impossible.
- Reproduce with **parametric primitives** (gradients / arcs / paths driven by animation state), not
  bitmap textures — resolution-independent, animatable, and headless can't load images anyway.
- **Centralize scene-wide constants**: ONE accent color (`ChamberAccent`) and ONE `LightRig` per
  mode — a re-tint or relight is then a one-line edit (`layer-stack.md`).
- **Opt-in params for shared composables.** When a shared composable (`RevealFlipCard`) needs
  per-mode behavior, add opt-in params that **default to no-ops** so other callers stay
  byte-identical — never fork the shared logic.
- Files < 550 lines (`Draw*` / `*Animation*` DSLs exempt — but a non-`Draw*` layer file is NOT).
  One subsystem/layer per file.
- Finish with `NPM_TOKEN=dummy ./gradlew :shared:compileKotlinIosSimulatorArm64` — the only check
  that catches a non-multiplatform API leaking into `commonMain`. After a structural refactor also
  run `:shared:testAndroidHostTest` (Konsist file-size/dependency rules).

## Progress cadence (when doing many iterations / showing a human)
Snapshot each render to a numbered folder and stitch a filmstrip:
```bash
cp shared/build/previews/machine@CHARGING.png "$D/iter07_lighting.png"   # after each iteration
ffmpeg -y -i "$D/iter02.png" -i "$D/iter05.png" -i "$D/iter10.png" -i <ref>.jpg \
  -filter_complex "[0:v]scale=248:461[a];[1:v]scale=248:461[b];[2:v]scale=248:461[c];\
  [3:v]scale=248:461[d];[a][b][c][d]hstack=inputs=4" "$D/montage.png"
```
A `[iter_a | iter_b | … | ref]` montage makes the trajectory (and remaining gap) legible at a glance.

## Reference caveats (always true here)
- References are AI/3D renders with **different framing** than our composition. Treat every diff as
  **directional, not pixel-exact** — match the *shape and behaviour of light/relief* by region.
  Whole-frame similarity scores are dominated by framing mismatch; region crops aren't.
- Cleanest diff = **isolated preview** × **layer-separated reference** (e.g. beam-on-black). Spend
  effort on the ambiguous additive-light layers; solid geometry mattes cleanly.

## Acceptance
- The `cmp.png` diff panel shows **only expected noise** (framing, chrome, card-size) in the region
  you targeted.
- A **2× zoomed crop** of the changed region (`ffmpeg -i out.png -vf "crop=W:H:X:Y,scale=2*W:-1"`)
  shows no new artifact — fixes routinely introduce their own tells (failure-catalog.md #16-18),
  and byte-size deltas or a tell checklist are not evidence. Look at pixels, zoomed.
- The **notan check passes AFTER the fix too**: blurred value masses still match the ref
  (bright mass in the right place, corners still dark).
- Behavior holds **across the pose sweep** (e.g. CHARGING needle *and* RISING bloom), not one frame.
- No tell from `failure-catalog.md` survives in the targeted region, and the scene-level passes
  (atmosphere, light interaction, global grade — `layer-stack.md` 9-11) exist, not just the object.
- iOS klib compile passes; host test passes if you refactored files.

## Validation pass — the evidence bundle (mandatory, last step before reporting)

Three consecutive sessions produced confident PASS claims that were false on inspection;
self-grading, not drawing, is the recurring failure. Therefore **no claim without its
artifact**. Before writing any report, produce `kmp/shared/build/previews/evidence/` containing,
for EVERY tell or gate you claim resolved:

1. `tellNN_mine.png` + `tellNN_ref.png` — the 2× crop of your changed region and the SAME
   region cropped from a reference frame. The claim is judged on this pair reading as the same
   kind of surface/light.
2. `blur_mine.png` + `blur_ref.png` — 16px boxblur of your full frame and the matching
   reference frame, plus (in the report) a mass-by-mass verbal description of EACH image
   written BEFORE the verdict. If the two descriptions differ, the gate failed — say so.
3. `numbers.txt` — every numeric gate's actual output: plate/field YAVG pair (materials.md
   polarity gate), and any other measured value the recipes define. Adjectives are not numbers.

Rules: a PASS stated in the report without its bundle entry is void and must be re-stated as
UNVERIFIED. Honest "still differs: …" notes are worth more than optimistic verdicts — the next
session builds on them. The reviewer re-runs these exact checks; discrepancies between your
report and your own bundle are the worst outcome.
