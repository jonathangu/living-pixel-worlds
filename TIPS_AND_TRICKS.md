# Tips, Tricks & Hard-Won Lessons for Living Pixel Worlds

Every tip, formula, and failure postmortem below comes straight from building [jonathangu.com](https://www.jonathangu.com/), [Last Star](https://www.jonathangu.com/last-star/), [Jade Gold Valley](https://www.jonathangu.com/jade-gold-tea/), and [Star Weave](https://www.jonathangu.com/star-weave/). Ready-to-run companion code lives in [`examples/`](examples/).

---

## Contents

1. [Pixel art & offline sprite pipeline tricks](#1-pixel-art--offline-sprite-pipeline-tricks)
2. [Pure-2D living world tricks (zero 3D engine)](#2-pure-2d-living-world-tricks-zero-3d-engine)
3. [WebGL2 pixel-art shader tricks](#3-webgl2-pixel-art-shader-tricks)
4. [Animation & game-feel tricks](#4-animation--game-feel-tricks)
5. [Dynamic WebAudio & haptic tricks](#5-dynamic-webaudio--haptic-tricks)
6. [Game design & clarity-first UI tricks](#6-game-design--clarity-first-ui-tricks)
7. [Zero-bundler site & verification guardrails](#7-zero-bundler-site--verification-guardrails)
8. [War-story ledger: real bugs & permanent fixes](#8-war-story-ledger-real-bugs--permanent-fixes)

---

## 1. Pixel art & offline sprite pipeline tricks

### 1.1 Never bilinear-downsample pixel art
Bilinear and bicubic filters ruin pixel art by inventing blended "mixel" colors along every edge. We use two deterministic replacements:

- **Geometric Medoid Downsampling (for painted vistas and illustrations):** Inside each target art pixel, sample a `4×4` interior grid over `[0.2, 0.8]` (skipping blurry sub-pixel edges) and pick the actual sampled RGB color with the smallest total L1 distance `sum(|r_a - r_b| + |g_a - g_b| + |b_a - b_b|)` to the other 15 samples. Zero invented colors ever appear. See [`examples/math/game_feel_kit.mjs`](examples/math/game_feel_kit.mjs).
- **Sub-Pixel Grid Phase Alignment + Center-45% Median (for high-res sprite sheets):** Search sub-pixel grid offsets `(ox, oy)` that minimize intra-cell RGB variance (`find_best_grid_offset`), then take the component-wise median of the center 45% of each cell (`extract_virtual_grid`). This kills JPEG ringing and edge anti-aliasing in one pass. See [`examples/pixel-forge/pixel_forge_minimal.py`](examples/pixel-forge/pixel_forge_minimal.py).

### 1.2 Ban pure black (`#000000`) and quantize in Oklab
Pure `#000000` looks flat and dead next to vibrant sprites, and Euclidean RGB distance picks muddy browns when quantizing.
- Replace `#000000` everywhere with a hue-shifted deep plum-indigo ink (`#161024`).
- Organize your master palette into hue-shifted ramps (cool violet/navy/teal shadows → rich midtones → warm cream/gold highlights) and match colors in **Oklab** with luminance weighted `1.18x` (`d = (1.18 * dL)^2 + da^2 + db^2`).
- Cache quantized RGB lookups keyed by `(r >> 2, g >> 2, b >> 2)` so full atlases quantize in milliseconds.

### 1.3 Chroma-key on solid `#FF00FF` magenta, never sky blue
Keying out blue skies punches holes in blue jackets, water, and ice armor.
- Prompt or paint backdrops in uniform `#FF00FF` magenta (or native alpha) with hard edges.
- Run a **border-seeded BFS flood fill** strictly from the image edges (`x = 0, w-1` and `y = 0, h-1`) — or strictly from `y = 0` for horizon panoramas — then strip semi-transparent halo pixels (`alpha < 160` or near-background RGB) touching transparent neighbors.
- Purge disconnected alpha islands smaller than 5 pixels, denoise isolated single-pixel interior speckles where 3+ cardinal neighbors share one color, and add a crisp **1 px exterior-only ink outline** (never paint outlines inside the silhouette).

### 1.4 Auto-extract selective emissive bloom masks
If you bloom the whole sprite, sand, wood, and light skin turn into glowing white marshmallows. Instead, bake a paired `-em` atlas automatically from each forged sprite:
- Keep cool neon highlights (`(b >= 210 || g >= 220) && max >= 0.84 && sat >= 0.42`), blazing fire/gold cores (`max >= 0.86 && sat >= 0.46`), and white-hot cores (`lum >= 0.94 && sat >= 0.14`).
- Explicitly reject matte warm surfaces (`r > g > b && lum < 0.68`, unless bright flame orange).
- In WebGL2, pulse only the `-em` pixels (and subtly bleed `0.24` of their color onto immediate 1 px opaque neighbors) so boss eyes, runes, and spell cores glow cleanly while armor stays sharp.

### 1.5 Pack grayscale FX once for 5× smaller atlases
Instead of storing five copies of slash arcs, bursts, and spell icons (fire, ice, lightning, poison, star), pack them **once in grayscale** and remap them at load time (or in the fragment shader) into 5-stop elemental palettes using perceptual luminance `0.299R + 0.587G + 0.114B`.

### 1.6 Always pad atlas frames by 1 px and audit automatically
- Put a **1 px transparent guard border** around every frame in your sprite atlas (`dx = frameW + 2`, `dy = frameH + 2`) so shader neighbor lookups for outlines and normal maps never bleed across adjacent cells.
- Run an automated **anti-slop audit** on every packed atlas that fails CI if:
  - `pure_black > 0`
  - `soft_alpha > 0` (any `0 < alpha < 255`)
  - Fill ratio falls below `0.14`
  - Multi-frame foot baseline drifts by more than `2 px` across an animation strip (stops floating/bobbing jitter).

### 1.7 Seamless 360-degree panoramas from one 127 KB image
Instead of shipping separate dawn, day, dusk, and night backgrounds:
1. Paint or generate each biome panel in even daylight against `#FF00FF` sky.
2. Feed the trailing `110 px` strip of land `i - 1` into the left side of land `i`; feed both the trailing edge of the last land and the leading `55 px` of land `0` into the closing panel so the 360° ring loops seamlessly.
3. At startup, index the single `2146×188` PNG into `<= 255` colors, classify materials straight from RGB rules (`LAMP` warm windows, `WATER` high-saturation blue, `GLOW` pale cyan crystals), compute per-pixel horizontal luminance slopes for directional sun shading, and precompute a `12 azimuth × 12 distance × 256 palette` lookup table with exponential sky haze `0.5 * (1 - b/11)^1.6`. Every frame blits into a `Uint32Array` in under 1 ms.

---

## 2. Pure-2D living world tricks (zero 3D engine)

Try all of these live in [`examples/pure-2d-living-world/index.html`](examples/pure-2d-living-world/index.html) or on [jonathangu.com/writing/pure-2d-pixel-worlds](https://www.jonathangu.com/writing/pure-2d-pixel-worlds/).

### 2.1 Pick an exact integer logical canvas (`384×216`)
`384×216` divides `1920×1080` by an exact integer (`5×`) and scales cleanly on Retina phones. Pair it with CSS `image-rendering: pixelated` and `ctx.imageSmoothingEnabled = false`. Never leave `will-change: transform` permanently on a pixel canvas — Chromium blurs nearest-neighbor canvases promoted to stale compositor layers.

### 2.2 Rotate solid 2.5D props with horizontal-slice sprite stacking
Store a model as 14–20 horizontal `Uint8Array(N * N)` material-ID slices (e.g., `1 = jade`, `2 = gold`, `3 = navy`, `4 = roof tile`):
- Draw slices bottom-to-top using one shared rotated `(cos yaw, sin yaw)` basis, shifting upward by `sliceGap` pixels per layer.
- Compute discrete surface normals from 6-neighbor voxel occupancy, rotate the normal by current yaw, dot against your directional key light, and index a 4-stop ramp `[shadow, mid, lit, specular]` per material.
- Expose `sliceGap` (`1.0x` solid up to `2.15x` exploded) so visitors can literally pull the 3D-looking object apart into flat 2D slices.

### 2.3 Drive grass AND water with one unified vector wind field
Write one zero-allocation `sampleWindInto(out, x, y, t, eyes, blasts)` function with squared-distance early rejection:
- **Ambient gusts:** `phase = 0.036*x + 0.022*y - 2.15*t`, `gust = 0.62*sin(phase) + 0.38*sin(0.48*phase + 1.3)`.
- **Counter-rotating wind eyes (hovering craft, dragons, or cursor):** Use elliptical distance `u = hypot(dx, dy * 1.45) / rOuter`:
  - **Inner eye (`u < 0.52`):** Flatten grass blades inward with tangential swirl into deep shadow teal.
  - **Outer crest (`0.52 <= u < 1.35`):** Push blade tips outward along `sin(((u - 0.52) / 0.83) * PI)` to catch a warm golden Kajiya-Kay highlight.
- **Strict shoreline mask:** Reject every grass root where `inWater(x, y)` is true, and draw concentric cyan/white water ripples strictly inside the exact same `inWater(x, y)` predicate. Zero grass ever pokes through water; zero ripples bleed onto grass.

### 2.4 Cluster grass brightness on a `4×4 px` world grid
Random per-blade brightness looks like TV static once upscaled 5× and ruins video compression. Hash base grass hue/value by `floor(ix / 4), floor(iy / 4)` so blades form cohesive painterly tufts.

### 2.5 Soft-compressed firelight + world-locked 4×4 Bayer dither
Additive white lighting destroys pixel palettes. Run accumulated light energy `m` through a soft shoulder before dithering:
```js
const softLight = m => (m <= 0 ? 0 : m / (1 + 0.68 * m));
const worldBayer = (wx, wy) => (BAYER4[(((wy | 0) & 3) << 2) | ((wx | 0) & 3)] + 0.5) / 16;
```
- Apply firelight to **upper blade tips only** while keeping roots dark emerald green.
- Always lock Bayer coordinates to **world `(wx, wy)`**, never screen `(sx, sy)`, so dither patterns stay rock-solid while the camera pans.

### 2.6 Exact physical depth sorting (zero dust bias)
For a 32-degree elevation view (`cos(32°) = 0.848`, `sin(32°) = 0.530`), sort characters, trees, petals, and sparks by:
```js
const depthKey = (y, z) => y * 0.848 + z * 0.530;
```
Never add a fake positive depth bias to dust or smoke — it makes particles float unnaturally in front of canopies and roofs.

---

## 3. WebGL2 pixel-art shader tricks

Full GLSL snippets live in [`examples/shaders/pixel_art_tricks.glsl`](examples/shaders/pixel_art_tricks.glsl).

### 3.1 Synthesize 3D dome + Sobel cel lighting from flat 2D sprites
You do not need hand-painted normal maps for every sprite to get rich dynamic spell lighting:
1. Sample the 4 cardinal neighbors (`L, R, U, D`) in the sprite atlas.
2. Compute an **edge normal** `eN` from alpha boundaries and an **interior Sobel relief normal** `iN` from luminance gradients.
3. Blend `iN` with a soft elliptical **3D dome normal** `dome` across the sprite's local UV (`[-1, 1]`), giving `N3 = normalize(vec3(n2, isEdge ? 0.38 : 0.76))`.
4. Step dynamic spell point lights (`step(0.46, ndl) * 0.54 + step(0.16, ndl) * 0.24`) and sun/moon directional lighting into **3 hue-shifted cel bands** (warm gold highlight, neutral midtone, cool indigo shadow).

### 3.2 Foot-anchored GPU squash-and-stretch without row-doubling stripes
Naive nearest-neighbor squash-and-stretch creates ugly doubled/missing horizontal scanlines.
- Anchor Y at the sprite's bottom foot line (`vRect.w`) and preserve volume (`sy = 1.0 + squash`, `sx = 1.0 / sy`), packing `squash ∈ [-0.28, +0.28]` into a spare attribute channel.
- When squashing or rendering at non-integer scale `k`, switch to an **analytical 2×2 texel area filter** (`wx`, `wy` over premultiplied alpha) with a crisp alpha cutout (`smoothstep(0.36, 0.72, aa)`). Sprites stay sharp with zero striped artifacts.

### 3.3 Bitwise Bayer 4×4 X-Ray foreground occlusion
When a tall canopy, pillar, or arch (`h >= 32`) passes in front of a hero or Guardian, pass up to 4 screen-space occluder ellipses `uOcc[4]` + ground depth `uOccZ[4]`:
```glsl
float od = length((px - uOcc[oi].xy) / uOcc[oi].zw);
if (od < 1.0 && (1.0 - smoothstep(0.36, 1.0, od)) * 0.86 > bayer4(px)) discard;
```
No transparency sorting bugs, no extra render target, and the hero's silhouette stays readable behind dense forest cover.

### 3.4 Quantize water shaders to 8 FPS
Smooth 60 FPS scrolling caustics clash with hand-animated pixel art. Snap water time to `tStep = floor(uTime * 8.0) / 8.0` for caustics, sun glints, wave ripples, and mirrored sprite reflections (clipped strictly to the heightmap water mask `waterG > 0.258`).

### 3.5 Always guard `pow()` for Apple GPUs & finite-check every point light
- On iOS Safari, GLSL `pow(x, y)` with even `-1e-6` produces `NaN` black pixels. Enforce `pow(max(x, 0.0), y)` in lint across every shader.
- Keep opaque pixel albedo `<= 0.72` RGB, set bloom threshold above `1.28`, put a dark-ink under-slice (`#0d1526`) beneath floating voxel craft, and separate opaque (`depthWrite: true`) from translucent shadow/rotor (`depthWrite: false`) passes.
- **Guard every dynamic point light and beam endpoint with `Number.isFinite`:** A single `NaN` coordinate in a WebGL2 light array poisons `dist2 = NaN` across the atmospheric pass and turns the entire terrain and every lit sprite pitch black.

### 3.6 Dark-Backing Contrast Sandwich, Alpha Erosion & Mode 6 Inhale Rings
Pure additive beams and spells turn into blown-out white soup the moment 3+ effects overlap, and linear alpha fades look like cheap transparent stickers. See [`examples/shaders/combat-vfx/`](examples/shaders/combat-vfx/):
- **Dark-Backing Sandwich:** Draw a `NormalBlending` saturated dark-ink under-sheath (`uInkPass = 1.0`, slightly wider) sharing the exact same instanced geometry right before the `AdditiveBlending` HDR core (`1.75–2.08`), then compress RGB with `softKnee(c) = c / (1.0 + max(0.0, l - 1.35) * 0.24)`. Overlapping Guardian and Family beams stay jewel-toned instead of washing white.
- **Noise Alpha Erosion:** Dissolve trailing smears, beams, and novas through a scrolling value-noise mask (`smoothstep(erodeThresh, erodeThresh + 0.22, noise)`) so energy breaks into sharp embers and wisps.
- **Mode 6 Inhale Contraction:** Pull anticipation energy *inward* (`r: 0.94 → 0.14`) with converging radial speed spokes on Boss telegraphs, Boss windups, and Guardian arrivals so players read the exact timing beat before release.

### 3.7 Foreground Contact-Spark Pass, Reserved Threat Grammar & Terrain-Only Stage Dim
In HD-2D pipelines where sprites render after world post-processing, contact hits can look flat and enemy bullets can vanish against bright snow. See [`examples/shaders/combat-vfx/foreground-contact-sparks.glsl`](examples/shaders/combat-vfx/foreground-contact-sparks.glsl) and [`examples/shaders/combat-vfx/stage-dim-shockwave.glsl`](examples/shaders/combat-vfx/stage-dim-shockwave.glsl):
- **Post-Sprite Foreground Pass (`depthTest: false`):** Render 4-point specular contact cross-stars (`kind 0`), dark-ringed crimson/magenta threat bullet diamond cores + velocity wakes (`kind 1`), and razor golden-white parry glints (`kind 2`) strictly *after* sprites without ever covering hero silhouettes.
- **Reserved Crimson/Magenta Threat Grammar:** Never share enemy threat colors with friendly hero spells. Dark contrast rings pop over bright snow; incandescent white-crimson cores pop over dark void arenas.
- **Terrain-Only Stage Dim & World-Anchored Shockwaves:** Cool and dim *only* the terrain composite pass before sprites render (making heroes, Guardians, and Boss supers pop with zero strobe flicker), and project strike `(x, z)` coordinates into screen UV so shockwave ripples radiate from the actual point of impact.

---

## 4. Animation & game-feel tricks

Runnable pure-JS implementations live in [`examples/math/game_feel_kit.mjs`](examples/math/game_feel_kit.mjs).

### 4.1 Mark Ferrari 12 Hz integer color cycling
Keep lava, aurora, marsh, and water pixels locked to the grid and rotate integer color-ring indices at `12 steps/sec`:
```js
export function cycleIndex(start, ring, step) {
  const r = Math.max(1, ring | 0);
  const s = (((step | 0) % r) + r) % r;
  return ((((start | 0) + r - s) % r) + r) % r;
}
```
Paint sparse `32×16` streak ramps (mostly transparent so base bands show through) and light surrounding stone with hard 3-band glow steps `[0.85, 0.60, 0.35]` instead of soft blur.

### 4.2 Biped vs. quadruped procedural gait & 5-beat attack arcs
Even an 8-frame walk sprite feels stiff if its head never bobs or leans:
- **C1 raised-cosine stride arc:** `s = 0.5 - 0.5 * cos(phase * 2*PI)`, shaped as `s^0.85` for bouncy quadrupeds and smoothstep `s*s*(3 - 2*s)` for humans, scaled quadratically by velocity so slow creeping never hops awkwardly.
- **Different shear hinges (`stiff`):** Humans bend above the ankle/knee (`stiff = 0.36`); compact quadrupeds (like a Frenchie) hinge lower near the paws (`stiff = 0.24`) with higher bounce (`0.145–0.21`) and a subtle idle chest-pant.
- **5-beat attack feel:** Coil *away* from the target during windup (`squash = -0.13`, negative sway) → snap *forward* on release (`squash = +0.15`, positive sway + small lunge hop) → brief compression settle (`-0.04`).
- **Always zero pooled render items:** Reset `sway = 0; stiff = 0; squash = 0;` every time you recycle a display-list object so a hero's dash lean never leaks onto a boulder.

### 4.3 Closed-form damped springs (zero allocations, zero tab-switch explosions)
Euler springs blow up when a browser tab resumes after 3 seconds. Solve `x'' + 2*z*w*x' + w^2*(x - target) = 0` analytically in closed form into a single module-level `Float64Array(2)` scratch buffer (handles underdamped, critically damped, and overdamped cleanly for *any* `dt`). Six tuned presets cover almost every UI and combat bounce:
- `squash` (`f: 7.5, z: 0.36`), `whip` (`f: 11, z: 0.55`), `lift` (`f: 10, z: 0.62`), `kick` (`f: 9.5, z: 0.44`), `bump` (`f: 12, z: 0.32`), `pop` (`f: 8.5, z: 0.38`).

---

## 5. Dynamic WebAudio & haptic tricks

Full standalone helper in [`examples/audio/silence_before_the_drop.mjs`](examples/audio/silence_before_the_drop.mjs).

### 5.1 "Silence Before the Drop"
Right before a lethal boss cataclysm, Guardian arrival, or 2-player finisher, don't just play a louder sound — **cut the room out first**:
1. Duck the music bus gain and sweep a lowpass filter down to `520 Hz` over `20 ms`, holding for `~200 ms` before sweeping back up.
2. Fire a 3-layer impact: `0 ms` sharp click transient → `15 ms` chest-thump sub-bass pitch drop (`68 Hz → 23 Hz`) → elemental chord / roar.
3. Pair with a short mobile haptic cadence `navigator.vibrate([22, 24, 52])` (guarded behind `try/catch` and disabled under calm/reduced-motion mode).

### 5.2 Voice caps & per-key throttling
In an action RPG with chains and explosions, uncapped audio distorts and stalls mobile Safari. Maintain:
- A hard polyphony voice cap (e.g., `VOICES = 14`), reserving a `must = true` bypass for boss cues and fanfares.
- A per-event timestamp map `canPlay(key, gap = 0.05)` so 20 simultaneous hits play one clean layered punch instead of a clipped buzz.
- Strict mute-until-gesture startup and silent fallback if `AudioContext` is blocked.

---

## 6. Game design & clarity-first UI tricks

### 6.1 The 20-second comprehension test (delete until it clicks)
Our first tea-house prototype failed because frame 1 threw 6 competing guest cards, bidirectional gift math (`1 -1 +1`), 9 stamp pips, and a 2-modal pour flow at the player. Deleting all of it and rebuilding **Jade Gold Valley** around 3 plain rules (tap a glowing plot → preview live golden adjacency synergy badges before spending gold → expand across 2 bridges) made first-time players understand the entire game in 20 seconds.

### 6.2 Two-Thumb Discipline (cut buttons until every tap matters)
Instead of stacking three competing right-hand buttons (`SLASH`, `ACT`, `RIDE`), cooldown bars, and bottom banners onto a phone screen:
- Collapse the entire game into **two thumbs**: left thumb moves while family spells auto-cast and evolve, and one elevated golden right-thumb **`SLASH`** button (`Space` on desktop) handles every reactive skill moment.
- Place the mobile `SLASH` button along the natural iPhone Pro Max thumb arc (`~142 px` above the bottom edge, nudged slightly inward toward center) rather than buried in the bottom-right corner.
- Keep traversal vehicles (Act II River Jet-Skiff, Act III Star-Runner, Act VI Family Star-Ship) as **seamless scripted chapter rides** — zero hop-on/hop-off modal button clutter.
- Enforce **strictly 1 Landmark Treasure Chest per Act** rendered in one consistent sculpted sprite style, and make side encounters (Ambush Braziers, Overlook Star Relics, Sanctuary Springs) visually unmistakable so the player never mistakes a side skirmish for a treasure upgrade.

### 6.3 Boss fights that stay readable and physical
- **Never repeat the previous opener:** Each boss rolls from 3 distinct-shape signature moves (line, ring, leap/cone) and transforms the arena with a unique **Battlefield Twist** (`Tidal Surge`, `Coral Reef`, `Abyssal Tentacle`, `Marsh Beacon`, `Molten Pillar`, `Lunar Mirror`, `Crown Obelisk`, `Star Anchor`).
- **Expanded arenas + 4× one-way tactical cover:** Give boss rings generous room (`445–520 px`) and 4 biome-matched solid cover bulwarks that block enemy projectiles while letting player shots sail cleanly over.
- **Kill-frame telegraph cleanup:** Check `telegraphOwnerLive()` in both simulation and view so red danger circles vanish on the exact frame a foe dies.
- **Physical breakable boss parts:** Give every boss a glowing breakable crest that snaps off into a spinning physics trophy, ricochets off arena rims, bowls through nearby adds, and stays permanently on the arena floor.
- **Frame-0 VFX visibility:** Never gate staggered impact columns with `if (lf <= 0) return;` — clamp `lf = Math.max(0.03, localF)` when `localF >= 0` so frame 0 is never invisible.

### 6.4 Zero-JS galleries & zero-storage state handoff
- Build full filterable art galleries with `<input type="radio">` + CSS `:checked ~` selectors so galleries work instantaneously even with JavaScript turned off.
- Hand off live state from homepage micro-games into full standalone games via compact URL query parameters (`?town=<base64url>`, `?vault=reefback&preset=inferno&hard=1`, `?whitebox=1`) — zero cookies, zero `localStorage`, and instant shareable links!

---

## 7. Zero-bundler site & verification guardrails

### 7.1 Zero-conflict `<script type="importmap">` cache stamping
Putting `?v=hash` on imports inside 80 `.js` files causes endless merge conflicts. Instead, compute one 10-character SHA-256 hash over all JS/CSS/HTML/art/WASM files and write a **single** `<script type="importmap">` + `<link rel="modulepreload">` block into `index.html`. Source `.js` files stay 100% free of `?v=` strings, and mobile Safari never serves stale ES modules.

### 7.2 Deterministic `game/` firewall
Keep every game's simulation folder (`game/`) strictly pure:
- Zero `Math.random` (use seeded PRNGs), zero `Date.now` / `performance.now`, zero DOM globals, zero timers, and zero imports from `view/` or `page/`.
- Result: you can run full 6-act campaign bots, 20-module Rust/WASM parity checks, multi-seed HD-2D clearance auditors, and boss balance tests headlessly in Node at **1,000× real-time** in seconds.

### 7.3 Executable checks beat 100 KB of prose docs
Prose guidelines drift; executable lint and test rules hold forever:
- Static lint enforces pure `game/`, single `requestAnimationFrame` loop per page, 800-line module cap, iOS-safe GLSL `pow(max(...))`, zero broken relative imports, and prose hygiene.
- Real-browser Playwright WebKit + Chromium suites verify iPhone (`440×956` @ 3× AppleWebKit) through 4K viewports, zero console/4xx errors, zero third-party hosts, `>= 44 px` touch targets, JS-off, WebGL-off, storage-denied, and `prefers-reduced-motion`.
- **Always visually inspect real screenshots** at phone and desktop sizes (using `?gl&full` so headless browsers don't silently drop to 2D fallback) before merging — automated tests catch crashes and overflows, not palm trees growing through lighthouses or duplicate chests side-by-side.

---

## 8. Multi-Height HD-2D World Engine & `?whitebox=1` Clearance Gate

Standalone runnable reference in [`examples/math/hd2d_surface_height.mjs`](examples/math/hd2d_surface_height.mjs).

### 8.1 Solving the "AI always builds a straight corridor" trap
Procedural top-down maps collapse into boring single-lane dirt strips unless elevation and loops are first-class structural data before art is placed:
- **Elevation hysteresis (`surfaceHeightAt(world, x, y, prevH)`):** Keep walk-over and walk-under bridges cleanly separated using the actor's previous height `prevH`. Walking north along the lower road (`prevH <= baseH + 0.55`) stays cleanly *underneath* the bridge deck (with Bayer 4×4 X-Ray fade over the hero); climbing an east/west stair ramp linearly interpolates `hLo → hHi` and locks the actor *onto* `deckH`.
- **Solid tunnel walls + elevated overlooks + one-way hops:** Flank every tunnel (Sea-Cave, Cypress Root, Ember Mine, Frozen Waterfall, Citadel Crypt, Nebula Conduit) with solid masonry/rock rectangles so actors never clip sideways, exit onto an elevated overlook with a floating Star Relic, and offer a one-way cliff drop back onto the main road.
- **Warm-vs-cool HD-2D zone lighting:** Anchor warm lantern pools at bridgeheads and overlooks against cool shaded light inside underpasses and tunnels so elevation reads at a glance.

### 8.2 Walkable `?whitebox=1` `[B]` inspector & automated BFS clearance auditor
Before trusting any procedural geometry change, inspect it in orthographic white-box mode (`?whitebox=1` or press `B`) showing decks, ramps, tunnel walls, shortcuts, and exclusion zones, and run a multi-seed BFS grid validator in CI (`check-world.mjs`) proving every act's main road, overpass, tunnel, overlook, kick-down plank, ice-chute basin, and star-ring loop stays 100% connected with zero overlaps against chests or boss arenas.

---

## 9. 20-Module `#![no_std]` Rust/WASM Zero-GC Compute Core

### 9.1 Static `.bss` scratch buffers & zero-allocator WASM (`109.4 KB`)
Compiling 20 simulation, physics, audio PCM, particle, and world-deck kernels into `wasm32-unknown-unknown` with `#![no_std]` and **zero heap allocator**:
- Eliminate `wasm-bindgen` glue bloat by exporting flat C ABI functions operating on fixed static `.bss` scratch buffers exposed via `memory.buffer` `Float32Array` / `Int32Array` views.
- Keep total binary weight tiny (`109.4 KB` for 20 modules, `core_version = 400`) with zero GC pauses on mobile Safari.
- Maintain a **bit-exact JS fallback** for every module and run a single automated parity test asserting exact numeric agreement (and `< 3e-8` float epsilon on continuous procedural WebAudio PCM buffers) across all 20 modules.

### 9.2 Why `<link rel="preload" as="fetch">` hurts iOS Safari (254 ms → 19 ms fix!)
On Apple WebKit, `<link rel="preload" href="core.wasm" as="fetch" crossorigin>` fails to match `fetch('core.wasm')` in `CachedResourceLoader` — causing WebKit to **download the WASM binary twice** and log an unused-preload warning!
- **Fix:** Emit a 1-line inline head prefetch right in `<head>`:
  ```html
  <script>if(typeof WebAssembly==='object'&&typeof fetch==='function')window.__lsWasm=fetch('wasm/star_core.wasm?v=...');</script>
  ```
- Consume `const resp = await (window.__lsWasm || fetch(url)); window.__lsWasm = null;` inside `wasm-boot.js`.
- **Measured result on AppleWebKit:** Exact `1` HTTP request (zero double-download), `0` console warnings, and WASM boot dropped from **`254 ms` → `19 ms`**!

---

## 10. Two-Thumb Sekiro Reactive Parry & Two-Color Threat Grammar

Standalone runnable reference + `mash_bot` vs `parry_bot` test in [`examples/math/reactive_parry_fsm.mjs`](examples/math/reactive_parry_fsm.mjs).

### 10.1 Making single-button parry deep without letting players mash to victory
- **Two-color threat phases:** Every enemy attack winds up in reserved **Crimson (`#ff3b5c`)**, then flashes a crisp **Gold Parry Glint (`#ffd86b`)** during the final `0.32s` counter window. Unparryable heavy moves remain **Crimson** right through impact — instantly communicating *"dodge or duck behind cover, don't parry!"*
- **Zero-cooldown parry refund + 3-chain escalation:** Pressing `SLASH` inside a Gold Glint (or near a deflectable projectile) triggers a **`0.00s` instant cooldown refund**, homes deflected shots straight back at the shooter, escalates a `1× → 2× → 3-Chain Star Counter`, and deals heavy boss stagger.
- **Anti-mash recovery escalation:** Pressing `SLASH` blindly on empty air steps up `whiffStreak` (`0.42s → 0.85s → 1.35s` recovery and trimmed grace frames) until the player pauses `0.90s` or lands a real parry. Verify every tuning change with automated `mash_bot` vs `parry_bot` stress runs!

---

## 11. Encounter Pacing, Mobile Payload Diet & Adaptive DPR

- **18 Hand-Authored Signature Encounter Rooms (3 per Act):** Pair readable pack roles (`Anchor + Shieldbearer + Disruptor + Flanking Archer`) with environmental toys (Powder Kegs, Swamp-Gas Vents, Gravity Boulders, Glacier Prisms, Citadel Lanterns, Star-Rings) and tune late-act enemy survival (`SMALL_LASTS`) so mobs live long enough to actually fire telegraphed moves you can parry!
- **32% Mobile Payload Diet (`52.3 MB → ~36 MB`):**
  - Re-encode background music tracks to `64 kbps` stereo 44.1 kHz AAC-LC with `+faststart` (`-33%` size with zero perceptible loss on phone speakers).
  - Resize full-screen manga/cut-in WebP plates to native display caps (`960×540` wide, `576×1024` tall, WebP q=78) and delete unreferenced dead plates (`-37%` size).
  - Convert remaining PNG backdrops to lossless WebP (`-10%`) and enforce WebP-only atlas links via CI guard.
- **Adaptive Mobile WebGL2 DPR:** Track rolling frame time in the WebGL2 stage; after 60 sustained slow frames (`> 26 ms`), step DPR smoothly from `2.0 → 1.5` to lock 60 FPS on thermal-throttled phones (skip under `?test` for deterministic screenshots).

---

## 12. War-story ledger: real bugs & permanent fixes

| Bug We Hit | Root Cause | Permanent Fix |
| --- | --- | --- |
| **Safari double-fetched WASM + logged preload warning (254 ms boot)** | WebKit `<link rel="preload" as="fetch" crossorigin>` failed to match `fetch()` in `CachedResourceLoader` | Replaced with 1-line `<head>` `window.__lsWasm = fetch(...)` promise consumed by `wasm-boot.js` (`1` request, `0` warnings, `19 ms` boot) |
| **Two mismatched Treasure Chests touching side by side** | Three systems (`map.chests`, Spatial Fork `risky`, and Overlook `wp.caches`) all drew chests, and fallback placement ignored chest clearance | Enforced strictly 1 sculpted `hd-prop-chest-2f` Landmark Chest per Act; turned Ambush Coves into crimson-gold Braziers and Overlook Caches into floating Star Relics + CI guard |
| **Palm tree growing straight through the Act I Lighthouse** | Gate landmarks (`prop-lighthouse`) were appended *after* ecological grove generation without pruning overlapping foliage | Added `placeGateLandmark()` pruning any existing props within `2.65` world units before placing Mid-Boss/Summit landmarks |
| **Render budget spiked past 600 items when parry glint fired** | `nameItems()` clobbered `.of = 'text'` → `'name'` on all 107 pixel-font glyph boxes of `"PARRY GLINT!"` | Set `bg.of = 'name'` only on the pill background while preserving `.of = 'text'` on glyph items |
| **Players could mash `SLASH` nonstop for near-invulnerability** | Fixed short dash cooldown + generous i-frames rewarded blind button spam over reading telegraphs | Added escalating whiff recovery (`0.42s → 0.85s → 1.35s`) + `0.00s` instant refund on Gold-Glint parries, verified by `mash_bot` vs `parry_bot` |
| **Gallery manga plates stretched vertically on Safari** | `.px-plate-wrap img` had `aspect-ratio: 16/9` without `height: auto` while inheriting intrinsic height attributes | Added explicit `height: auto; aspect-ratio: 16 / 9; object-fit: cover;` |
| **Neon speckled voxels on hovering ship** | Interleaved `vec4` pos + `vec3` color in `InstancedInterleavedBuffer` scrambled RGB floats | Bind separate `THREE.InstancedBufferAttribute` buffers |
| **Glowing white blob sprites & pools** | Pixel albedo `> 0.85` + double-mixed foam crossed bloom threshold `1.28` | Keep albedo `<= 0.72` RGB, dark-ink under-slice (`#0d1526`), `depthWrite: true` on opaque slices |
| **Additive white-out during multi-beam overlaps** | 10+ overlapping `AdditiveBlending` beams/rings clipped RGB past `(1, 1, 1)` into featureless white soup | Dark-Backing Contrast Sandwich (`NormalBlending` ink pass under `AdditiveBlending`), clamped HDR (`1.75–2.08`), and GLSL `softKnee()` |
| **Entire terrain & lit sprites turned pitch black** | One `NaN` coordinate in `frame.lights` poisoned `post.lightPos` and `sprites.lights` across all lit pixels | Guard `light()` and beam/sweep endpoints with `Number.isFinite` before GPU upload |
| **Enemy shots lost against bright Act IV snow** | Friendly and enemy spells shared hues and lacked dark edge separation over white snow | Dedicated post-sprite foreground pass (`vfx-front.js`) drawing dark contrast rings + crimson/magenta white-hot diamond cores |
| **Black pixels on iPhone Safari** | GLSL `pow(x, y)` on slightly negative `x` after grading | Lint rule banning `pow(` without `max(` or `abs(` |
| **Row-doubling stripes during squash** | Nearest-neighbor sampling under non-integer `sy` scale | Analytical 2×2 premultiplied-alpha area filter during squash/stretch |
| **Cardboard-sliding quadruped walk** | 8-frame walk had `0 px` head bob and human ankle hinge (`0.36`) | Raised-cosine arc + higher bounce (`0.145–0.21`) + lower paw hinge (`stiff = 0.24`) |
| **Invisible boss cataclysm on frame 0** | `if (lf <= 0) return;` skipped all 18 columns on impact frame | Clamp `lf = Math.max(0.03, localF)` whenever `localF >= 0` |
| **Orphaned red danger circles** | Ground telegraphs outlived dead enemies | Check `telegraphOwnerLive()` in both sim and view |
| **Sprint lean leaking onto rocks** | Recycled pooled display-list objects kept stale `sway`/`stiff` | Zero every optional field inside `put()` on allocation |
| **Polka-dot artificial grass** | Uniform cell scatter with constant blade height | Modulate survival + height with 2-octave world noise + `4×4 px` brightness clusters + road/water masks |
| **Blurry pixel art with pink/blue holes** | Bilinear downsampling + blue-sky chroma key | `#FF00FF` border flood-fill + sub-pixel grid phase alignment + center-45% median / 4×4 geometric medoid |
| **Blurry pixel canvas on scroll & private-browsing crashes** | Permanent `will-change: transform` + unguarded top-level `localStorage` reads | Apply `translate3d()` only while peeling (`style.transform = ''` at rest); wrap storage in `try/catch` and pass micro-game state via URL params |
