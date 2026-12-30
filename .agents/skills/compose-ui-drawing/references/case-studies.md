# Case studies — worked convergence examples

## A — the HOLOGRAPHIC beam (additive light, vs `frame_001`)
Target: a razor-thin **brilliant** beam from a dais, a **base flare** fanning up, low fog, motes.
1. **Beam blank** → harness pumped only 2 frames, sequential `animateTo` never advanced → **step the
   clock ~60fps** in `PreviewRenderer`.
2. **Missing searchlight cone** → animated **god-rays** (Screen wedges, per-ray sine phase, length/
   alpha scaling with energy).
3. **Needle thin but grey** (brightness tied to energy) → **decouple**: core holds a brightness floor
   once ignited while `width` tracks energy → thin AND brilliant.
4. **Top too wide/murky** → taper the volumetric **halo** into a cone (tight top, wide base).
5. **Base flare only during RISING** → key a hot foot kernel + lateral anamorphic streak to `alpha`
   so the deck bloom shows during the needle too.

## B — the MACHINE door (solid geometry, vs `frame_040`) + chamber light
First the RISING chamber (additive): the flat-dark interior needed the reference's volumetric flood →
add **god-ray fan + vertical light column + hot dais pool** to `ChamberLight`, keyed to `flare` so it
blazes at RISING/SUSPENDED and calms at REVEALED. Then the CHARGING **door** (solid), split into
`DoorBase/Armor/Hardware/Glow` and converged one file per iteration:
1. **Accent orange→red** — one constant (`ChamberAccent`) re-tints the whole machine.
2. **Density** — tile a bevel-plate lattice; the seam clip carves the interlock.
3. **Break the grid** — varied plate sizes + corner-cut bitmask so plates nest, not tile.
4. **Recess depth** — darken `DoorBase` so gaps become shadow crevices.
5. **Hinges/wheel** — angular barrel hinges + a spoked hand-wheel replace soft lozenges.
6. **Red follows plates** — express seams in the armor's `nx` space so they trace plate joints;
   **route each half differently** (asymmetry).
7. **Cohesive lighting** — top-lit + center-bulge Screen sheen over the plates.
8. **Central spine** — a raised seam-edge rail per half → the vault's lit central column.
9. **Greebles** — louver vents + stencils for industrial density.
Then **card sizing**: `RevealFlipCard` gets opt-in `risingOffsetY`/`risingScale` (no-op defaults)
so the machine card materializes small+low on the dais, settling to the hero pose at reveal.

Each step: edit ONE layer file → render `machine@<STAGE>` with `-Ppreview.compare` → read the diff →
next discrepancy. Validate all stages + iOS klib + host test before declaring done.

## C — the 2026-07 four-animation photo-realism review
All four animations rendered across CHARGING/RISING/SUSPENDED/REVEALED and compared against
`temp/{holo,draw,machine,vault}.mp4`. Outcome: no subsystem below "correct technique", but every
subsystem stops at layer-stack pass 7-8 — atmosphere, light interaction (wrap/reflections/
secondary illumination), and the global grade are missing repo-wide. Two subsystems drew light
as geometry (vault beam) or light without a receiver (machine chamber) and read as child
drawings. Full verdict table + tells: failure-catalog.md. Prescriptions per failure:
- **Vault beam**: delete outline `drawLine`s; Gaussian cross-section strips; blown slot kernel +
  floor pool + anamorphic streak; fog-blob wisps instead of sine strokes; motes clipped inside
  the cone (light-effects.md "Volumetric beam").
- **Machine chamber**: build the greebled near-black backdrop first (reuse door plate primitives
  at depth-plane values), THEN let the existing column/fan light those plates; hash-vary the
  rays; keep reds on seams (materials.md "Backdrops", light-effects.md "God rays").

## D — the DRAW tunnel full-arc rebuild (2026-07, vs `temp/draw.mp4` f001–f209)
The whole 8.7s clip rebuilt as one-subsystem-per-file layers off ONE scene clock (Scene/
Architecture/NeonTraces/Corridor/Burst/Silk/SettleWall/Embers/PackBox). What decided convergence:
1. **Probes beat eyeballs** — five iterations stalled on "too dense" until scanline peak probes
   measured the truth: self-similar gate ladder R=1.37, tube ky/kx=1.65, camera gliding at
   ×1.59/s (one gate/680ms — the contact sheet "fast rush" was self-similarity aliasing), floor
   lights confined to an outer lane (centre column max 84), far LEDs staying bright (213/255).
2. **Both structural breakthroughs were domain switches**, not nudges: per-surface trace paths →
   cross-surface 3D polylines (the giant ceiling→corner→wall bracket motif); static peak fits →
   consecutive-frame motion tracking.
3. **Numeric gates closed the gaps prose couldn't**: ref f096 has NO >200-luminance core disc at
   the VP row (centre = needle convergence) — mine measured 75px and the fix followed from that
   number; a recorded "wall too light" gap re-measured as 20 points too DARK (gap lists rot —
   re-measure before re-fixing).
4. **Phase-pinned comparison** — a looping tunnel at an arbitrary phase sits up to one level-ratio
   off the ref frame; density judgments chased an octave illusion until the phase was pinned.
Full recipe: flythrough-tunnels.md. Constants live in project memory (your own scene-constants
note); evidence in your previews output dir (e.g. `shared/build/previews/evidence/`).

## E — the 2026-07-20 draw review round (user-directed deviations, commit 3889c77)

Four user complaints against the working tunnel, each fixed in 1-2 iterations because every fix
was ONE named parameter family or ONE style switch: glow radii scaled together (halo 0.16→0.028
bay-units + pool 1.55→1.12× + wash pulled to the trench — tell #22); silk fills → stroked
borders with roots at the origin (tell #23; centre-Y probe 232 settled it); the sleeve's silver
monogram + caption → the two-colour brand mark (materials.md glyph recipe); the ref's card-rise
pull inverted to a box-only slide (card static, sleeveGive 0.72·cardH).

What generalizes:
1. **A user redirection is a fidelity-contract amendment, not a bug report.** Record each as an
   INTENTIONAL DEVIATION in three places — code comment at the site, the scene-constants memory,
   and the commit message — or a later ref-matching session will "fix" it back. The reference
   stays directional for those subsystems (compare like beats, ignore the deviated quality).
2. **Old acceptance numbers survive a style switch as REGRESSION gates**: after the glow cut,
   the walkway YAVG probe (55 vs ref 60) proved the floor didn't over-darken; after the petal
   switch, the burst-core ladder (192/174) proved no donut came back. Re-run the standing probes
   after every deviation — they are what keeps a deviation from silently dragging its
   neighbours.
3. Loop mechanics that cost a round-trip each: ffmpeg `hstack` needs identical WxH on every
   input (`scale=W:H` explicit — `scale=W:-1` rounds differently per source); in zsh,
   `$var[$i:v]` inside an ffmpeg filter string is array slicing — brace as `${var}` or avoid
   shell-function-built filter graphs.
