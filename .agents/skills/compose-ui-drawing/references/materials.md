# Materials — lit surfaces, metal, plates, pseudo-3D (the "solid geometry" half)

Geometry is the opposite of light: it IS allowed edges — but never full-alpha outlines. Realism
comes from shading order (layer-stack.md passes 2-6) under one `LightRig`.

## The prop recipe (proven by pack sleeve + printer deck; extend, don't shrink)

Layer order for any object, all in its silhouette path:
1. **Silhouette** — die-cut path; notches/chamfers in the outline do more than any interior detail.
2. **Base albedo** — 3-4 stop gradient in the object's own tone family.
3. **Form shading** — darken away-from-light side per `LightRig` (not always bottom!).
4. **Specular** — Screen radial offset *toward* the light. On brushed metal make it
   **anisotropic**: an elongated streak band along the grain (flat ellipse gradient, or a band
   of 1px low-alpha lines with jittered luminance) — a round highlight on brushed metal is a tell.
5. **AO** — dark radial sunk into recesses, under lips, at contact lines.
6. **Rim/edge strokes at alpha ≤ 0.6** — and only on **light-facing edges**; shadow-side edges
   get a *dark* accent. A uniform-width, uniform-alpha rim all the way around is a tell.
7. **Micro-texture** — ~50 hash-placed low-contrast scratches/mottles. **Wear has logic**:
   cluster at edges, handles, contact points — uniform scatter reads as noise filter.
8. **Cast shadow** — hard near contact, softening with distance. No shadow = floating sticker.

Then the two passes everyone forgets (the "acceptable → great" gap):
9. **In-face mottling** — 2-4% alpha FBM variation inside each face so flat-shaded quads stop
   reading as Gouraud CSS (→ atmosphere.md for FBM).
10. **Environment response** — the object reflects its scene: a blue-lit slot tints the deck
    plates near it; a gold burst rims the pack. An object shaded only by its own palette looks
    composited from a different photo.

## Painter's-algorithm quads — `face()` (printer deck pattern)

Cheapest pseudo-3D in Canvas: trapezoid quads in ONE normalized space (`p(nx, ny)`), painted
back-to-front, each with its own gradient; near-black slits between faces read as machined
recesses. Improvements over the current printer:
- Drive each face's luminance from `shade(normal, rig)` instead of hand-picked gradients — the
  whole object then relights coherently and no face contradicts the key light.
- Add pass 9 mottling per face; perfectly smooth faces are the deck's remaining CSS tell.

## Structure before texture — primary/secondary/tertiary forms

A hard-surface object is DESIGNED top-down; texture cannot rescue a field that was never
designed (the 2026-07 door failure mode: 30+ plates, still "a lot of rectangular boxes, not
coherent as a door"):
1. **Primary (4-7 regions):** the object's architecture — silhouette, the seam split, a thick
   border frame, and *functional zones* (hinge column, lock housing, wheel boss). Draw and
   verify THIS first: blur mine + ref to ~16px — a designed door still shows its frame/seam/
   zones; greeble soup blurs to uniform mush. Do not proceed until the blurred pair agrees.
2. **Secondary:** subdivide each primary region into a few large chamfered panels that FILL
   the region and align to its edges.
3. **Tertiary:** greebles — small plates, bolts, vents, stencils — live INSIDE secondary
   panels and respect their boundaries.
Two enforcement rules:
- **Panel lines flow and close.** Pick a small set of guide lines per axis (3-5 columns/rows +
  the seam) and snap every plate edge to them so edges continue across neighbours and form
  closed regions. Independently-offset boxes read as scattered stickers regardless of count.
- **Detail is load-bearing.** Panels group AROUND hardware (hinges get reinforcement blocks,
  the wheel sits in a circular boss with radial panels). Ask of every greeble: what does it
  hold together? Decorative scatter reads instantly as fake.

## Plate language (armor, walls, machine rooms)

What separates "machine" from "toy":
- **Relief lives in the EDGES, not the fills.** In hard-surface references every plate and the
  field it sits on share ONE narrow dark value band (fills within ~±10% of each other); a plate
  is defined by a 1-2px bright light-facing edge, a dark seam on its shadow side, and a fill
  that barely differs from its neighbour. **If plates are lighter than the base they sit on,
  they read as stickers** — this exact polarity error survived two fix passes on the machine
  door (2026-07) because the old wording here said "dark base so lit plates pop". Wrong lever:
  the base is dark because *everything* is dark; pop comes from edge highlights + seam shadows.
  **Numeric gate (this tell survived three passes graded by eye):** crop one plate fill and the
  adjacent field, then `ffmpeg -i crop.png -vf signalstats -f null - 2>&1 | grep YAVG` for each.
  Plate YAVG within ~±15% of field YAVG, else tell #19 stands — log both numbers, not adjectives.
- **Full coverage.** Plates tile edge-to-edge; the base layer shows ONLY as thin seam lines.
  A plate with visible field around all four sides is floating, not mounted.
- **Many small angular plates** — few big plates is the other half of the toy tell.
- **Chamfers, not radii.** Straight 45° corner cuts with CRISP corners — no cornerRadius
  anywhere on armor. Corner-cut bitmask (`drawPlate(x,y,w,h,tone,cutMask)`) generates a varied
  interlocking lattice from one primitive; vary plate sizes so it nests, not tiles.
- **Bolts anchor plates.** A small screw-slot bolt at most plate corners (per-bolt highlight +
  shadow) is what visually fastens the lattice to the door; boltless plates float.
- **Micro-texture is selective and fine.** Carbon-weave/crosshatch belongs *inside a few
  recessed panels* at a fine scale — a uniform coarse hatch over the whole field reads as
  fabric wallpaper.
- **Detail density gradient** — greeble the focal zone densely, thin out toward the periphery.
  Uniform detail everywhere flattens the image and wastes draw calls; the eye needs a hierarchy.
- **Asymmetry** — route mirrored halves differently; perfect mirror symmetry is a tell.
- **Accents trace seams** — LED/glow lines live ON plate joints in the same `nx` space
  (→ light-effects.md "Neon").

## Printed glyph marks — stacked-rect monograms (SR sleeve logo pattern)

Parametric logo glyphs built by stacking same-winding rects into one filled Path (TunnelPackLogo):
- **Never stroke the union** — Stroke draws every rect's own outline, so internal joint edges
  appear across the glyph. The union only renders clean as a FILL.
- **Bevel/dark edge = a translated dark copy underneath**: `path.translate(offset)` → fill
  near-black → translate back → gradient fill on top. Reads as the asset's black bevel and
  separates overlapping glyphs (the R over the S) without any stroke.
- **Colours come from the brand asset, not the scene palette** — sample the logo file (e.g. white
  S, electric-blue R) and give each glyph its own alpha param so the imprint can fade with its
  surface independently. A "monochrome silver" restyle of a two-colour mark is a brand bug, not
  a lighting choice.

## Backdrops are geometry too (the machine-chamber lesson)

An interior "background" is not a color — it's the darkest depth plane of the same plate
language: near-black (`~0xFF12161C`, never `#000`) wall/floor plates with AO seams, drawn at low
contrast, THEN lit by the scene's light effects. Build the receiver before the light. Reuse the
foreground's plate primitives at lower value/contrast — depth planes are the same vocabulary,
faded (→ atmosphere.md "Depth planes").
