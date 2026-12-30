# The compositor's layer stack — how an Adobe expert would build each frame

A matte painter / After Effects compositor never draws "a beam" or "a door" as one thing. They
build a **pass stack**, bottom to top, and the stack order IS the realism. Translate it 1:1 into
DrawScope call order inside (or across) layer files:

| # | Pass | Adobe equivalent | Compose translation |
|---|------|------------------|---------------------|
| 1 | Notan / blockout | 4-value posterized underpainting | big value masses only; match ref *blurred* before any detail |
| 2 | Base albedo | flat fills + gradient maps | per-object 3-4 stop gradients |
| 3 | Form shading | multiply layer, painted with the light | darken faces by `dot(normal, LightRig.dir)` |
| 4 | AO | multiply, crevices/contacts | dark radials sunk into gaps, under overhangs |
| 5 | Cast shadows | multiply, hard→soft with distance | offset dark shape, edge softens as it falls further |
| 6 | Specular | screen/linear-dodge dots & streaks | Screen radials/streaks, offset toward light; anisotropic on brushed metal |
| 7 | Emissive | add layer — the light sources themselves | blown-white cores (alpha ≥ 0.9) where light is born |
| 8 | Bloom pyramid | duplicate emissive → gaussian blur ×2-3 radii → screen | same emissive redrawn 2-3× larger via radial gradients at ~0.3 / ~0.1 alpha |
| 9 | Atmosphere | fractal-noise fog, dust, depth haze | FBM fog blobs + motes **between depth planes**, not one veil on top (→ atmosphere.md) |
| 10 | Light interactions | light wrap, reflections, bounce | rim-light subjects facing sources; mirror emissives on glossy floors (→ atmosphere.md) |
| 11 | **Global grade** | adjustment layers: tint, vignette, grain | ONE top overlay: ambient tint, corner vignette, sparse speckle |

**Why our four animations plateau at "acceptable":** every subsystem stops at pass 7-8 and skips
9-11 entirely, and nothing shares a light model. Individually shaded objects composited with no
atmosphere, no interaction, and no grade always read as *stickers on black* — that is the
remaining gap between ours and the reference renders, even for the subsystems that work.

## LightRig — one light model per scene, injected everywhere

The expert pins a note: "key light top-left, warm; ambient deep blue." Encode it:

```kotlin
internal data class LightRig(
    val dir: Offset,        // normalized, points FROM light (e.g. Offset(-0.35f, -0.94f))
    val key: Color,         // e.g. warm white 0xFFFFF2E0
    val ambient: Color,     // shadow tint — never pure grey/black, e.g. 0xFF0E1420
)
// Face luminance for painter's-algorithm quads (approximate 2D normal is fine):
fun shade(n: Offset, rig: LightRig): Float = 0.25f + 0.75f * maxOf(0f, -(n.x*rig.dir.x + n.y*rig.dir.y))
```

Every pass reads the same rig: face gradients, specular offsets, cast-shadow directions, rim
lights. One rig per mode file (like `ChamberAccent`), so relighting the scene is one edit.
**Greys are never neutral** — shadow greys lean toward `ambient`, lit greys toward `key`. Pure
`Color(0xFF808080)` anywhere is a dead pixel.

## Notan-first matching (squint pass)

Experts match blurred value masses before any detail. Add to the loop, whenever a subsystem
starts >"clearly wrong" from the ref:

```bash
# blur both to 8px and compare masses — detail is noise at this stage
ffmpeg -y -i build/previews/<name>.png -vf "boxblur=8:2" /tmp/mine_blur.png
ffmpeg -y -i ../temp/reference-frames/<mode>/<frame>.png -vf "boxblur=8:2" /tmp/ref_blur.png
```

If the blurred pair doesn't match (where is the brightest mass? how dark are the corners? how
many value steps?), fixing detail is wasted work. Match masses → then edges → then micro.

## The global grade overlay (pass 11) — cheapest realism per line of code

One `Canvas` drawn last over the whole stage:

```kotlin
// 1. Ambient tint — unifies every layer's colors (Screen for lift, or low-alpha plain for milk):
drawRect(rig.ambient.copy(alpha = 0.05f))
// 2. Vignette — sinks corners, focuses the eye:
drawRect(Brush.radialGradient(
    listOf(Color.Transparent, Color.Transparent, Color.Black.copy(alpha = 0.42f)),
    center = center, radius = size.maxDimension * 0.75f))
// 3. Grain — sparse deterministic speckle breaks CSS-smooth gradient banding:
repeat(420) { i ->
    val a = if (hash(i*3+2) > 0.5f) Color.White else Color.Black
    drawCircle(a.copy(alpha = 0.020f + 0.025f * hash(i*3)),
        radius = 0.6f + 0.9f * hash(i*3+1),
        center = Offset(size.width * hash(i*5), size.height * hash(i*5+2)))
}
```

Keyed to a slow shimmer if you want live grain. This single overlay makes disparate hand-drawn
layers read as *one photographed scene* — it is the highest-leverage missing pass in all four
current animations.

## No real blur? Fake the pyramid

AE leans on Gaussian blur for everything; commonMain Canvas has no portable blur. The stack
above never needs one: every "blurred duplicate" is the same shape redrawn as a radial/linear
gradient that ends transparent. When a shape is too complex to gradient-ize, draw its glow as
2-3 blurred-silhouette *approximations* (soft radials at its extremities) — the eye reads bloom,
not contours.
