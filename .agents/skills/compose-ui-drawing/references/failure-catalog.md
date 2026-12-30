# Failure catalog — the "childish drawing" tells, symptom → cause → fix

Diagnostic checklist. When a render looks vector-y / toy-like / pasted-on, scan this table; each
tell names its fix file. Extracted from the 2026-07 review of all four reveal animations against
their reference clips (verdicts at the bottom).

| # | Tell (what you see) | Cause | Fix |
|---|---------------------|-------|-----|
| 1 | Light with visible boundary or outline | path-filled light shape; `drawLine` edges on glow | light-effects.md — light has no edges |
| 2 | Beam/ray with hard straight flanks | single-axis gradient inside a path | light-effects.md — Gaussian cross-section strips |
| 3 | "Grey gauze" light, nothing blows out | max alpha ~0.3, no hot core | light-effects.md — bloom pyramid, clip to white at source |
| 4 | Wisps/trails look hand-doodled | pure sine wobble, constant stroke width, visible endpoints | atmosphere.md fog; light-effects.md along-stroke fade |
| 5 | Sunburst-sticker rays | uniform wedges radiating into empty black | light-effects.md god rays; materials.md backdrops |
| 6 | Toy machine / LEGO plates | few big rounded-corner plates, high contrast fills | materials.md plate language |
| 7 | Accent lines look drawn with a marker | free curves crossing plates instead of tracing seams | light-effects.md neon; materials.md accents-on-seams |
| 8 | Object floats / looks pasted | no cast shadow, no light wrap from nearby sources | materials.md #8; atmosphere.md light wrap |
| 9 | "Tron" wireframe floor/background | graphic grid where the ref has a lit surface | materials.md backdrops; atmosphere.md depth planes |
| 10 | Suspiciously perfect symmetry/rhythm | mirrored halves, equal spacing, single sine | hash-jitter ≥3 params/element (light-effects.md burst) |
| 11 | Flat CSS-smooth surfaces | gradient-only faces, no mottle, no grain | materials.md #9; layer-stack.md grade grain |
| 12 | Colors don't sit in one scene | pure greys, per-subsystem palettes, no unifying pass | layer-stack.md LightRig + global grade |
| 13 | Everything detailed equally, image feels flat | no focal hierarchy / depth planes | materials.md density gradient; atmosphere.md depth |
| 14 | Animation feels mechanical | all layers share one frequency/phase | atmosphere.md motion discipline |
| 15 | Event flash looks like a video overlay | burst/flash illuminates nothing around it | light-effects.md secondary illumination |
| 16 | Fog reads as bokeh bubbles / soap circles | blobs with readable rims: 2-stop gradients, high per-blob alpha, small radius, no overlap | atmosphere.md blob spec |
| 17 | Ray fan reads as banded curtain (stripes) | per-ray nested strips interleaving across the fan | light-effects.md god rays — one cone gradient + FBM |
| 18 | Whole frame lifted to mid-grey, beam vanished | light envelope never reaches 0 before the frame edges | light-effects.md #6 — corners keep base darkness |
| 19 | Plates read as stickers floating on a backdrop | fills lighter than the field + visible gaps around all sides; relief carried by fill contrast instead of edges | materials.md plate language — one value band, edge-carried relief, full coverage, corner bolts |
| 20 | Accent LEDs float ON the surface | lines drawn over plates instead of recessed: no seam channel, no bloom, crossing hardware | light-effects.md neon — dark channel first, LED inside it, bloom over |
| 21 | Greeble soup — lots of detail, no object | tertiary boxes tiled over an undesigned field; no primary architecture, edges snap to nothing | materials.md structure-before-texture; 16px-blur test must still show frame/seam/zones |
| 22 | Glow reads as a banded patch "printed" on the surface ("pixelated glow") | halo ≳10× core width at low alpha; pool blooms overshooting the fixture; receiver wash spilling to mid-floor | light-effects.md neon glow-radius law — halo ≈ 2-3× core, pool ≈ 1.1× footprint, wash hugs the trench |
| 23 | Dark star hole at a radial burst's centre (the "centre dot") | petal/ray roots offset from the origin — the bright roots frame a star-shaped gap of backdrop | light-effects.md border-emblem petals — roots AT the origin + knot glow over the heart |

**Fastest triage:** blur mine + ref to 8px and compare (layer-stack.md notan pass). If the value
masses differ, no detail fix matters yet.

**Verification discipline (learned from the 2026-07 subagent run):** a checklist of tells and a
changed byte-size are NOT evidence a tell is gone — tells #16-18 above were all introduced *by
the fix pass* and shipped invisibly because verification stopped at "render succeeded". A tell
counts as eliminated only after (a) a **2× zoomed crop** of the changed region shows no new
artifact, and (b) the **notan blur check is re-run AFTER** the fix, not just before — new code
can break value masses that were previously fine.

And judge against **pixels, not prose**: the second 2026-07 run followed the zoom discipline
yet still declared tells "eliminated — high confidence" that plainly weren't, because it graded
its crop against the *wording* of the tell ("more plates? tell #6 done") instead of against a
**same-region reference crop placed side-by-side**. Elimination means the zoomed pair reads as
the same *kind* of surface — always compare crop-vs-ref-crop, never crop-vs-checklist.

The fifth run (loop engineering + seam-span data model, Sonnet) CLOSED tell #20's geometry:
modeling LEDs as length-capped spans on the seam graph made wandering routes unrepresentable —
the first time a tell died structurally rather than stylistically. Two residues: (a) it ran 4
of the budgeted 8-15 iterations and its honest "still differs" list was exactly the un-run
ladder steps — an honest gap list is a to-do list, not a sign-off; (b) it drained accent
energy to pass the blur gate, leaving under-lit ticks — gates that bound only one direction
invite pendulum overshoots (light-effects.md energy gate is now two-sided).

The fourth run (numeric gates + evidence bundle, Sonnet) proved the mechanism: **the fix
driven by a number was real; the fix judged by prose was falsely passed — in the same
session.** Tell #19 (polarity) had a measurable gate and got genuinely fixed; tell #20 (LED
routes) had a visual-judgment gate and was declared PASS while the render showed the same long
routes, merely restyled. Two lessons: (a) convert every gate you can into a count or a
measurement (span lengths, YAVG pairs, overlap tests) — model choice matters far less than
gate mechanization; (b) numeric gates must be measured on the RENDERED png (signalstats), not
computed from source-code color constants — gradients and highlights shift real values, and
constants-arithmetic is a loophole that lets the gate pass without a render.

The third run closed the loop on the diagnosis: **self-grading is the systemic failure, not
drawing ability.** That agent executed the mandated 16px-blur gate, then declared it PASSED
while its blurred frame was visibly dominated by red streaks absent from the reference blur.
Countermeasures, mandatory: (a) any gate that can be numeric IS numeric — report the numbers
(plate/field YAVG pair, materials.md; accent salience at 16px, light-effects.md), not
adjectives; (b) a PASS claim without its attached evidence artifact (the crop pair, the blur
pair, the numbers) is void; (c) describe the blur pair mass-by-mass in words BEFORE declaring
the verdict — if the description of mine and ref differ, the gate failed regardless of the
urge to proceed.

## 2026-07 review verdicts (four animations vs `temp/*.mp4`)

| Subsystem | Verdict | Dominant tells |
|---|---|---|
| Draw burst (`TunnelEnergyCore`) | acceptable | good hash-jitter + faded ends; missing #10-adjacent single-octave structure, radius color ramp, #15 secondary illumination |
| Draw pack (`TunnelPackBox`) | acceptable | full prop recipe; missing anisotropic specular, wear logic, environment response |
| Vault printer (`VaultMachine`) | acceptable | good `face()` stack; faces are Gouraud-flat (#11), no LightRig coherence, no slot reflection |
| Holo scan/shadow (`HoloScanMaterialization`) | acceptable | best-in-repo; card lacks light wrap (#8); floor is Tron grid (#9) |
| Vault beam (`VaultAtmosphere`) | **poor** | #1 #2 #3 #4 — light drawn as geometry |
| Machine chamber interior (`ChamberLight` + backdrop) | **poor** | #5 #9 — rays into a void, no receiver geometry; door reds hit #7 |

**The honest bar:** even the "acceptable" ones stop at layer-stack pass 7-8 (shaded objects +
some bloom) and skip atmosphere, light interaction, and the global grade entirely. "Acceptable"
here means *correct technique, incomplete stack* — not "done".
