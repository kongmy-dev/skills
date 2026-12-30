# Locating & preparing a reference frame

Companion to `SKILL.md`. How to *get* a reference image, turn awkward source formats into something
you can view/diff, and score the match. Read this when you don't yet have a clean `frame_NNN.png` to
compare against, or when the reference is a video / SVG / composited image.

## 1. Where references already live
```
temp/reference-frames/<mode>/frame_NNN.png   # extracted key frames (mode = holographic|machine|…)
temp/<mode>.mp4                              # the source clips the frames came from
temp/reference-frames/<mode>/frame_NNN.jpg   # smaller previews of the same frames
```
Pick the frame whose **beat** matches the pose you're rendering (ignition vs bloom vs settle), not
just any frame — see "A pose's look depends on the frame time" in SKILL.md.

## 2. Extract a frame from a source video (ffmpeg is available; ImageMagick/PIL are NOT)
```bash
# One frame at a timestamp:
ffmpeg -y -ss 00:00:00.4 -i temp/holographic.mp4 -frames:v 1 temp/ref_charge.png
# A strip of frames every N seconds into a folder:
ffmpeg -y -i temp/holographic.mp4 -vf fps=10 temp/reference-frames/holographic/frame_%03d.png
```
Then `Read` the PNG directly to view it.

## 3. Rasterize an SVG reference (you cannot `Read` an SVG directly)
`qlmanage` flattens gradients into dark silhouettes — avoid it. Use a real engine:
```bash
cd temp && (python3 -m http.server 8791 >/dev/null 2>&1 &) ; sleep 1
```
Then in the in-app browser: `preview_start {url:"http://localhost:8791/<file>.svg"}`,
`resize_window` to the SVG's WxH, `screenshot`. (`file://` URLs are blocked, hence the localhost
server.) Kill it after: `pkill -f "http.server 8791"`.
Note: an auto-**traced** SVG posterizes soft gradients into flat blobs — for glow/light work a raster
frame is usually a *better* reference than its trace. Vectors help only for hard-edged geometry.

## 4. Compare — the built-in strip and the measured score
- **Visual (fast):** `-Ppreview.compare=<ref.png>` on any `renderPreviews` call writes
  `<name>.cmp.png` = `[mine | ref | diff]`. The diff panel is a difference-blend heat map (bright =
  pixels disagree). Path is resolved relative to `kmp/` (the Gradle root), or pass an absolute path.
- **Numeric (measured region delta):** crop both to the region you care about, then ffmpeg SSIM/PSNR:
  ```bash
  ffmpeg -hide_banner -i mine.png -i ref.png -lavfi \
    "[0:v]scale=430:800,crop=430:270:0:530[m];[1:v]scale=430:800,crop=430:270:0:530[r];[m][r]ssim" -f null -
  ```
  (Here `crop=W:H:x:y` isolates the bottom band — the base — so the beam/chrome don't dominate the
  score.) A standalone `[mine|ref|diff]` builder also lives at `scratchpad/cmp.sh` when present.

## 5. Make the diff clean: isolated previews × layer-separated references
The diff panel is only as useful as its signal-to-noise. Two multipliers:
- **Isolated preview** — render `holographic_beam` (not the full `holographic` stage) so fog, chrome,
  and particles don't pollute the diff of the beam you're tuning.
- **Layer-separated reference** — a reference containing ONLY that subsystem on black (e.g.
  beam-on-black). Diffed against the isolated preview, the result is almost pure signal. Worth asking
  the human for, or producing, when a full-frame diff is too noisy to act on. Concentrate effort on
  the ambiguous **additive-light** layers; solid geometry mattes cleanly and rarely needs it.

## 6. Reference caveat (always true here)
The references are AI/3D renders with **different framing** than the Compose composition. Treat every
diff as **directional, not pixel-exact** — match the *shape and behavior of light* by region. Whole-
frame similarity scores are dominated by framing mismatch and are misleading; region crops aren't.
