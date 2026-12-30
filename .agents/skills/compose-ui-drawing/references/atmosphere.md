# Atmosphere & integration — fog, noise, depth, light wrap, reflections, motion

The passes (layer-stack.md 9-10) that turn separately-drawn subsystems into one photographed
scene. All four current animations skip these — it is the main "acceptable vs great" gap.

## Value noise + FBM (pure Kotlin, commonMain-safe)

Photoshop's Clouds/Fractal Noise, in ~20 lines. Deterministic (same input → same frame), no
platform random:

```kotlin
private fun hash2(ix: Int, iy: Int): Float {
    val v = sin(ix * 127.1f + iy * 311.7f) * 43758.5453f
    return v - floor(v)
}
internal fun valueNoise(x: Float, y: Float): Float {
    val ix = floor(x).toInt(); val iy = floor(y).toInt()
    val fx = x - ix; val fy = y - iy
    val u = fx * fx * (3f - 2f * fx); val v = fy * fy * (3f - 2f * fy)
    val a = hash2(ix, iy); val b = hash2(ix + 1, iy)
    val c = hash2(ix, iy + 1); val d = hash2(ix + 1, iy + 1)
    return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v
}
internal fun fbm(x: Float, y: Float, octaves: Int = 4): Float {
    var sum = 0f; var amp = 0.5f; var fx = x; var fy = y
    repeat(octaves) { sum += amp * valueNoise(fx, fy); fx *= 2.02f; fy *= 1.97f; amp *= 0.5f }
    return sum
}
```

Uses: fog blob placement/alpha, intensity variation along rays/filaments, in-face mottling,
irregular flicker. Sample it at element granularity (per blob / per segment), never per pixel.

## Fog & smoke

Fog = 6-12 overlapping soft radial blobs per depth band, parameters from `fbm(i·k, t·slow)`:
position drifts slowly, alpha 0.04-0.12, radius large (0.2-0.5 × width). Two bands minimum —
behind the subject and in front of the floor. Smoke wisps are **wide soft blobs chained along a
drifting path**, not thin stroked lines (the vault-wisp failure: constant-width sine snakes).
Independent slow time phase per blob; fog moving in lockstep reads as a sliding texture.

**Blob spec — violate any of these and you get bokeh bubbles, not fog** (the 2026-07 subagent
regression: FBM-placed blobs that rendered as a soap-bubble overlay):
- Each blob is a `radialGradient` whose **last stop is alpha 0 AT the rim** and whose middle
  stop is already ≤ half the peak (e.g. `[c@a, c@0.4a, Transparent]`) — a 2-stop gradient or a
  plain `drawCircle(color.copy(alpha=…))` leaves a readable circular edge.
- Peak alpha ≤ 0.08 per blob; density comes from **overlap (≥ 50% radius)**, never from opacity.
- Radius ≥ 0.15 × width — small bright blobs read as bokeh/orbs no matter the gradient.
- Acceptance: zoom the region to 2× — **no individual blob silhouette may be identifiable.**
  If you can count the blobs, it is not fog yet.

## Dust motes

- **Only meaningful inside light volumes** — light revealing dust is the strongest volumetric
  cue. Clip motes to the beam/ray path; motes in darkness are visual noise.
- Vary radius AND alpha AND softness per mote (hash): big+soft = near/out-of-focus, small+sharp
  = far. Uniform dots read as a particle sticker.
- Drift on 2 frequencies (slow rise + tiny FBM wander), never straight lines.

## Depth planes (atmospheric perspective)

3-4 planes, each further one: value pulled toward `LightRig.ambient`, contrast halved, detail
density halved, edges softer, saturation down. Reuse the same drawing primitives as the
foreground — a backdrop is the same vocabulary faded, not a different (flatter) style. This is
what the machine-room reference does that our flat-black interior doesn't.

## Light wrap (subject over bright background)

When a card/pack sits in front of a light column or burst: the light **wraps** its edges. Draw a
rim gradient a few px wide along the subject's silhouette edges *facing* the source, in the
source's color, Screen, alpha ~0.2-0.5 keyed to source energy. Without it the subject is a
cutout pasted over the glow — currently true of every card in the four animations.

## Reflections (glossy floors)

Mirror the emissives (LED strips, beam foot, hot slot) vertically below the ground line:
flipped, faded by a vertical gradient to nothing within ~0.2 × height, alpha 0.1-0.25, slightly
darker/cooler. Only emissives + brightest speculars reflect — don't mirror geometry. One of the
cheapest "this floor is real" cues, used by the holo + machine references.

## Motion discipline

Nothing photographed moves in lockstep:
- Every animated layer gets its own frequency AND phase (hash-offset), like the burst's per-ray
  flicker — extend the courtesy to fog, motes, glow breathing.
- Two-frequency layering (slow drift + small fast tremor) beats one perfect sine.
- Events cast light: a flash must momentarily brighten neighbouring surfaces (Screen wash keyed
  to the event envelope), or it reads as a video overlay (→ light-effects.md "Burst").
