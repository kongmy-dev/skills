# Fly-through / self-similar tunnel scenes — measurement-first recipe

Companion to `SKILL.md`. Read this when the reference is a camera flying through a repeating
environment (corridor, tunnel, shaft, star-gate), or any looping video-derived scene where the same
structure recurs at multiple scales. Worked example throughout: a looping corridor scene
(a `tunnel/` mode matched to `temp/<mode>.mp4` — its measured constants kept in project memory).

The one-sentence version: **decode the reference into NUMBERS before building anything — five
iterations of eyeballing "too dense" lost to one afternoon of pixel probes that measured the truth.**

## 1. Decode the reference numerically (before writing any Kotlin)

ffmpeg + python stdlib only (no PIL/ImageMagick here). **Gotcha: piping JPEG→rawvideo silently
produces zero bytes in this ffmpeg build — convert to PNG first**, then probe the PNG.

```bash
ffmpeg -y -i fNNN.jpg pNNN.png
# One scanline as raw gray bytes → python peak/run detection:
ffmpeg -v error -i pNNN.png -frames:v 1 -vf "crop=720:1:0:589,format=gray" -f rawvideo - | python3 -c '
import sys; d=sys.stdin.buffer.read()
# local maxima above threshold → feature x-positions; or threshold runs → extents'
# Region average luminance (value-mass gate):
ffmpeg -v error -i img.png -vf "crop=W:H:X:Y,format=gray,scale=1:1" -f rawvideo - | xxd -p  # one hex byte
```

Measure, in order:
1. **The scale ladder.** Peak-probe a scanline through the VP; feature distances from the VP give
   the per-level ratio. Constant ratio ⇒ the scene is **self-similar / exponential in z** (most
   AI/3D looping tunnels are), not linearly-spaced geometry. DRAW measured R≈1.37 steady.
   *Trap:* if peaks come in pairs (two bars per bay), adjacent-peak ratios alias to √R — check
   alternate-peak ratios too, and reconcile against a visible-level count before committing.
2. **The camera.** Two features of known cross-section position on two axes give kx and ky
   independently — expect a non-square tube (DRAW: ky/kx = 1.65, confirmed on two gates).
3. **Motion — from consecutive frames, never from a contact sheet.** Track ONE lateral feature
   across 5–10 frames; its scale rate (×/s) is the camera speed: BAY_MS = ln(R)/ln(rate) seconds.
   *Trap:* self-similarity makes thumbnails look like a fast strobe (DRAW "felt" ~5 gates/s;
   measured ×1.59/s = one gate per **680 ms** — a glide). *Trap:* radial/longitudinal lines
   through the VP are **motion-invariant** — they never move under forward travel; only lateral
   features (bars, rungs, rect edges) carry speed information.
4. **Light lanes and absences.** Probe where light is NOT: DRAW's centre column max was 84/255 —
   floor lights live only in an outer lane (x 0.36..0.98); the walkway is dark. Absences carve
   structure as much as presences.
5. **Palette.** Region-average 6–10 material samples (lit wall, shade, recess, floor, sill, far
   band) — these become the palette object verbatim.

## 2. Build: one projector, exponential ladder, per-bay interleave

- **One camera for every layer** (`TunnelCamera`): `screen = vp + (x,y)·k/z`, plus
  `thickness(t,z)` for projected stroke widths. Architecture, LED traces, and later effects all
  project through it, so a trace lands on a geometry edge by construction.
- **Exponential gate ladder**: `z_k = Z0 · R^(k − frac(t/BAY_MS))`, k in K_MIN..K_MAX. The loop is
  seamless *by construction* (the z-set is identical at frac=0 and 1). Negative k bays cover the
  near frame edges; elements exit via the screen borders, so no popping.
- **Geometric within-bay interpolation**: `z(u) = zFront·(zBack/zFront)^u` — every bay is then an
  EXACT scaled copy of the next (self-similar like the reference). Linear-in-z interpolation
  subtly distorts each bay and breaks the recursion.
- **Paint far→near, interleaving passes per bay** (architecture, then its emitters), so nearer
  geometry occludes farther strips like a real fly-through.
- **Author traces as 3D polylines (x, y, u), not per-surface 2D paths.** The bold reference motifs
  are usually corner-spanning — one continuous strip running along the ceiling, turning at the
  wall corner, and dropping down the wall. Per-surface trace models cannot express that; the DRAW
  corridor stalled at "many small elements" until the data model changed. Clip each segment at a
  z-plane in front of the camera (interpolate the crossing).

## 3. Separate fade laws per pass (the far-field look lives here)

| Pass | Law |
|---|---|
| Architecture fills | fog lerp toward near-black with z, plus a near-camera dim (the frame-edge falloff) |
| Emitter cores/glow | stay BRIGHT far out (DRAW ref measured 213/255 near the aperture); they disappear by getting **hairline-thin** (perspective width with tiny minimum clamps), plus a mild taper |
| Halo | atmospheric — fades with fog like the architecture |
| End cap | a near-black plate at the last gate; the compressed far levels overlap additively into the reference's tiny bright centre knot |

Mixing these up produces either a dense bright mesh (no taper) or a dead centre (fogging the
emitters). If the mid-field still looks flat, brightness is usually wrong in the WASH (additive
glow over the receiver), not the palette — measure base fills separately from the composite before
dimming paint (DRAW's +18 wall excess was glow alpha, its fills were already darker than the ref's).

## 4. Animate: one scene clock, overlapping envelopes, die-by-fade

- Every effect reads ONE `sceneTimeMs`; per-phase envelopes are overlapping ramps
  (`ignite`, `burst`, `breakout`, `settle` …), never sequential stage restarts. A stage flip must
  not freeze or restart anything (skill rule; verified by rendering across the boundary).
- Long-lived layers **die by fade while still moving** — the DRAW corridor keeps flying as it
  fades under the burst; freezing it reads instantly as a bug.
- The gesture-wait hold keeps slow ambient motion (silk keeps waving, embers drift) — a safe hold
  pose, not a freeze-frame.
- **Loop seam gate**: render t and t+BAY_MS, mean |Δ| per pixel should be ≈0 (DRAW: 0.012/255).

## 5. Compare honestly: phase, beats, numbers

- A looping scene at an arbitrary phase can sit up to a full level-ratio off the reference frame —
  **pin one phase** (or render a small phase sweep once) before judging density/size, else every
  iteration chases an octave illusion.
- Match per-beat, against the pinned scene score (SKILL.md temporal section): ignition frame,
  breakout frame, hold frame — not one favourite frame.
- Numeric gates that carried this scene: region YAVG pairs (±15), core-disc run width at a
  threshold through the VP row (ref f096 had NO >200 disc — its centre is ray convergence, and the
  fix followed from that number, not from "make it dimmer"), lane extents, object width fractions
  (sleeve 0.237 vs 0.235), event windows in ms vs source frames (±3 frames), loop seam.
- **Re-measure a gap before re-fixing it.** One recorded DRAW gap ("wall too light") had the
  DIRECTION wrong — measurement showed it 20 points too dark. Gap lists written from memory rot.

## 6. Stall escalation ladder (formalizes SKILL.md's stall rule)

1. Same discrepancy after ~3 parameter nudges → stop nudging; re-read the structure recipe.
2. Still stalled → change the **data model or the measurement domain**: per-surface paths →
   cross-surface 3D polylines; static peak fits → motion probes; eyeball density → octave counts.
   Both DRAW breakthroughs (giant corner bracket, glide-not-rush speed) came from a domain switch,
   not a better nudge.

## 7. A burst/explosion INSIDE the tunnel (from the 2026-07-20 explosion rework)

- **One wavefront data model, many consumers.** A screen-space explosion that relights a 3D scene
  needs TWO measured radius ladders on one clock: `needleReach(t)` (ray tips, fast) and
  `relightRadius(t)` (the light's claim front, lagging ~400–600 ms — rays visibly cross
  still-cyan geometry before it re-tints). Drive ray length, per-gate warm lerp, received-light
  wash, ember birth and the global grade from these two functions, and the whole event grows as
  one organism. Probe the ladders as: gold-extent on the VP row per frame (tip ladder) and the
  R−B hue flip frame of a NEAR emitter region (claim ladder).
- **Consumption follows the claim.** After the front crosses a gate, the glow swallows it
  (~500 ms later): fade claimed gates' traces ~92% and fills ~70%. That "eaten from the far end"
  progression — not a uniform fade — is what reads as the corridor dying into the burst.
- **Screen-blend roots clip.** N overlapping additive ray roots on one pixel = pure white pupil
  or, "fixed" with a ring offset, a donut. Neither exists in real refs: jitter roots on a SMALL
  ring (~len·2–5%, floor ~4px) AND plug the middle with one modest hot disc (the convergence
  mass). Verify with an 11×11 mean-Y ladder per beat (ref-style cores run ~180 starburst →
  ~145 breakout → ~85 silk) and a 2× crop — the donut is invisible at 1×.
- **Row-probes underread discrete fans.** A radius probe along one pixel row only sees rays that
  cross that exact row; past ~40% width the number stalls even when tips reach the corners. Use
  the row probe for the REF (continuous glow) and calibrated visual pairs for a drawn fan — or
  accept a ~1.1× ladder overshoot so the visible extent lands on ref.
- **Broad petal lobes need the gradient ALONG the spine.** A radial-from-origin gradient across a
  wide cubic band lights only its root and reads as strings no matter how wide the path is
  (the 2026-07 silk stall). Linear root→tip stops + 3–5 jittered interior strands = fibrous silk.
- **Sample the wavefront PER ELEMENT, never per bay.** One warm/consumed sample per gate flips
  whole bays as units — the relight reads as bricks flipping, and the feathered front can never
  appear inside a bay. Sample where each primitive lands on screen: base-plane quads get
  near/far-edge samples fed into their depth gradient, small quads a centroid sample, full-width
  beams split into ~4 lateral pieces, and traces subdivide in screen space (~0.14 w pieces)
  chunked by |Δwarm| ≤ 0.08 so pre-burst output is byte-identical. Re-hue alone is not a flood:
  the claimed surfaces must also LIFT in value (scorch that brightens) plus an additive wash,
  a molten annulus riding the claim radius, and crackle veins whose tips hug the front.
- **Never wide-stroke a closed outline to make it bloom.** A pooled rect stroked at 2× halo
  width reads as a stadium-shaped ghost ring, and its floor MIRROR strokes a second ring
  (2026-07 iterations 5–7). Closed shapes pool as one FILLED radial gradient over the footprint;
  their reflections are soft patches, never strokes.
- **Glossy-floor reflections are free through the projector:** re-stroke each trace with
  y → 2−y (mirror about the floor plane) through the SAME camera — wider, dimmer, no hot core.
  Clip the mirror pass to the tube's lower band (y ≥ ~0.15) first: mirrored ceiling/high-wall
  strips land stroked ghosts mid-floor, while a rough floor only carries legible reflections of
  what sits near it. Floor-mounted strips are their own reflection — give them a faint
  under-pool, not a mirror.
- **ffmpeg sheet traps:** the image2 sequence demuxer silently drops frames when size OR pixel
  format changes mid-sequence — normalize every tile (scale+pad+`format=rgb24`) BEFORE tiling;
  and yuv420 JPEG crops snap odd geometry (convert full-frame to PNG first, then crop).
