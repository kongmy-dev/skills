# Light effects — recipes per effect type (beam · bloom · burst · neon · scan · god rays)

The one law over all of them: **light has no edges.** Alpha must reach zero before the shape's
own bounds in *every* direction the light extends. If you can see where an effect stops — a path
edge, a stroke endpoint, an outline — it reads as a vector shape, not light. Corollaries:
- Never `drawLine` an outline on a light shape (the vault beam's "bright edges" failure).
- Never let a stroked path show endpoints: stroke with `linearGradient(Transparent→color→Transparent)` *along* the path.
- A single gradient axis is a tell: `verticalGradient` in a beam path fades top/bottom but
  cliffs left/right. Volumetric falloff is 2-D — compose two axes or chain radials.

## Volumetric beam / light column (vault beam = the known failure)

Reference beams are wide soft floods: Gaussian cross-section, blown base, internal structure.
1. **Cross-section first.** 3 nested vertical strips at widths 1×/2×/4×, alphas ~0.5/0.22/0.09,
   each `horizontalGradient(Transparent → white → Transparent)` — that approximates a Gaussian.
   Apply the vertical envelope (bright at base, dying with height) as a *separate* multiplier.
2. **Blown core at birth.** Where the beam leaves the slot: a small kernel at alpha ≥ 0.9 white
   + a floor pool ellipse + a horizontal **anamorphic streak** (wide flat radial). Light clips
   to white at its source; a beam peaking at alpha 0.34 is grey gauze.
3. **Internal structure.** Vertical FBM-modulated streaks inside the column (2-4% alpha
   variation) — real shafts are not uniform (→ atmosphere.md for FBM).
4. **The medium.** Motes and low fog *inside the beam volume only* — light revealing dust is
   the single strongest "volumetric" cue. Clip motes to the beam path.
5. **Wisps are fog, not lines.** If the ref shows rising wisps, they're wide soft smoke blobs
   with FBM drift — not thin sine-wobble strokes (constant width + periodic wobble = doodle).
6. **The envelope must die before the frame.** Beam + fog + haze *multiplied together* must
   reach ~0 well inside the edges — the scene's corners keep their base darkness. If the whole
   frame lifts to mid-grey, you've traded "hard-edged beam" for "no beam at all" (the 2026-07
   vault regression): the value masses are wrong even though every individual shape is soft.
   Check: blur to 8px (notan) — the bright mass must still be a column, not a wash.

## Bloom pyramid (every emissive, always)

Any light source gets three coincident draws, all `BlendMode.Screen`:
hot core (small, alpha ≥ 0.9, white) → colored glow (2-3× size, ~0.3, effect color) → wide haze
(5-6× size, ~0.1). One radial at one alpha reads flat; the pyramid reads photographed. This is
the AE "Glow" plugin done by hand.

## Burst / explosion (draw burst = acceptable; here is "great")

The current `TunnelEnergyCore` proves the base recipe: N rays with `hash(i)` independently
jittering angle/start/length/width/flicker, ends faded by along-stroke gradients. What separates
it from the reference:
1. **Three octaves of structure, not one.** ~8 thick faint long streaks + ~30 medium rays +
   ~100 fine short sparks. One size class = drawn; three = organic. (Counts are fine for a
   one-shot event; scale down for ambient loops.)
2. **Color ramps by radius.** White at core → gold → amber → deep ember at the tips. Sample the
   ramp per-ray from normalized end radius; uniform gold everywhere is a tell.
3. **Anamorphic core.** A horizontal streak flare through the hot center at peak energy.
4. **Secondary illumination — the big one.** The explosion must light its neighbours: rim-light
   the pack silhouette in burst gold, wash the corridor walls with a brief Screen tint keyed to
   burst energy. An event that illuminates nothing looks pasted on (same receiver law as god rays).
5. **FBM along rays** so intensity flickers *along* each filament, not just per-ray.

## Border-emblem burst petals (draw silk = the working model)

Fill-vs-border is a DESIGN axis, not a fidelity error — pin which one the contract wants before
iterating (the draw reference's silk is solid flame-lobes; the shipped look is a user-directed
line-art emblem). The border recipe:
1. Keep the organic spine geometry (root → jittered tip, belly control points pushing both edges
   out) and build the same closed lobe path — then **stroke it, never fill it**: a wide soft pass
   (`alpha ≈ 0.35`, width ~0.015·unit) under a crisp bright pass (~0.005·unit), both
   `StrokeJoin.Round`, both Screen.
2. Brush the stroke with a `linearGradient` **along the spine** (hot root → gold → transparent
   tip) — the border stays root-bright and the outline never shows a naked endpoint.
3. **Roots start AT the origin.** An offset root (even 6% of length) leaves a star-shaped hole of
   backdrop framed by bright roots — the "dark centre dot" tell (#23). A soft knot glow over the
   heart keeps the convergence bright; verify with an 11×11 centre-Y probe (bright ≈ 230, not a
   dark pit).
4. Interior striation (thin jittered strands riding the spine) survives the style switch — it is
   what keeps stroked petals from reading as clipart loops.

## Neon / LED accent strips (machine door red = the known failure)

Accent light only reads real when it **traces geometry**: short straight segments hugging plate
seams / panel edges, expressed in the same normalized coordinates as the plates so they follow
joints for free. Free-roaming curves painted across surfaces read as marker doodles.

**Glow-radius law (2026-07-20 draw corridor):** a neon tube reads *glowing* when its halo fringe
is ~2-3× the white core's width; at ≳10× core with low alpha the same light reads as a patch
PRINTED on the surface, and its long soft gradient bands visibly on dark backdrops ("pixelated
glow" — tell #22). The ratio governs the receivers too: a closed fixture's pooled bloom stays
≈1.1× its footprint (an overshooting disc is the printed patch again), and skirting/wall wash
hugs the emitter's trench — a flat gradient quad reaching mid-floor is a painted sheet, not
received light. These radii are ONE parameter family: when a review says "reduce the glow to
10-20%", scale halo + pool + wash together and re-run the same receiver probes (walkway YAVG)
to confirm the floor didn't over-darken.

**Span placement needs two more constraints (sixth 2026-07 pass):** (a) **hardware exclusion
zones** — the span model must reject spans whose rendered position intersects hardware bounds
(wheel, lock, rollers); "endpoints at hardware" means *terminating at*, never *crossing*.
(b) **Verify coordinates against rendered landmarks, not comments** — the door halves' nx axis
was mirrored (left half: 0=outer→1=seam; right half: 0=seam→1=outer because its `leftEdge` IS
the seam), so spans placed per the comment landed on the wheel while the report claimed the
geometry guard passed. After placing data-driven elements, locate one known landmark in the
render and confirm your coordinate arithmetic against it before trusting any position.

**Define LEDs as DATA, not paths.** Two sessions "fixed" the accents by restyling the stroke
while keeping the same long freehand `Path` routes — the geometry failure survived because it
lived in the route data. Model each accent as a span on the armor's own seam graph, e.g.
`(seamId, t0, t1)` referencing the shared guide lines, with span length capped (~≤ 0.12 × door
height) and endpoints at joints/hardware. Correct geometry then becomes a property of the data
model — a wandering route is unrepresentable, and the renderer just styles spans (channel →
lip → core → bloom).
- Each segment: thin bright core + one-radius soft glow (mini bloom pyramid).
- Terminate segments at hardware (a bolt, a junction) or fade the ends — no naked endpoints.
- On glossy floors, mirror the strips (flipped, faded, ~0.15 alpha) — see atmosphere.md.
- **Energy budget gate — TWO-SIDED:** blur your frame to 16px — accents must dissolve into the
  value masses, exactly as the reference's do. If your blur is dominated by red/cyan streaks
  that the reference blur doesn't show, the accents are too long, too thick, or too bright.
  (Third 2026-07 pass failed here: its "circuit" polylines were the single most salient
  structure in the blurred frame.) But the gate bounds only the UPPER end: at 1× the cores must
  still read white-hot with visible bloom, at the reference's segment density. The fifth pass
  overshot the other way — a handful of dim maroon ticks that pass the blur gate trivially
  because they're barely visible at all. Fixing an over-strong effect by draining its energy is
  a pendulum swing, not a fix: match the reference's 1× salience AND its 16px dissolve.

## Scanline / print edge (holo scan = the working model)

Keep as the template: `DstIn` vertical alpha ramp (solid above, ghost below), Screen glow band
fading both directions, white-hot zigzag core (deterministic right-angle jogs off `shimmer`, not
freehand wobble), endpoint radial flares where the line meets the card edges.

## God rays / light fan (machine chamber = the known failure)

A wedge fan radiating into empty black is a **clipart sunburst**. Rays need three things:
1. **A receiver.** Build the backdrop geometry first (greebled walls at near-black — never `#000`
   void), then let rays brighten those surfaces (→ materials.md, layer-stack.md pass order).
2. **Non-uniformity.** Hash-vary each ray's width, length, alpha; FBM-modulate intensity along
   the ray. Uniform wedges at equal angles are the loudest tell.
3. **Soft flanks.** Each ray's cross-section fades like the beam recipe — no hard wedge edges.
   **But do NOT stack nested strips per ray in a fan**: adjacent rays' strip edges interleave
   into visible dark/light banding (the 2026-07 machine regression — a "banded curtain"). For a
   fan, draw ONE soft cone gradient for the volume, then modulate it with FBM streaks and a few
   hash-varied brighter shafts on top. Nested-strip cross-sections are for a single isolated
   beam only.
