# Visual & Game-Engine Craft

Concrete rendering, animation, audio, and architecture techniques used across [jonathangu.com](https://www.jonathangu.com/), Last Star, Jade Gold Valley, and Star Weave. For full walkthroughs and copy-paste specifications, read [Building Living Pixel Worlds on the Open Web](https://www.jonathangu.com/writing/visual-craft-handbook/) ([raw Markdown](https://www.jonathangu.com/writing/visual-craft-handbook/handbook.md)) and [Pure 2D Pixel Worlds, Zero 3D Engine](https://www.jonathangu.com/writing/pure-2d-pixel-worlds/).

---

## 1. Zero-Bundler Static Architecture

- Plain HTML, CSS, and native ES modules with no build step, no runtime bundler, and zero third-party CDNs or analytics.
- Deterministic content-hash cache busting on game assets so browsers get fresh modules immediately after every deploy without stale cache bugs.
- Strict module boundaries enforced by static lint checks: simulation logic stays pure and deterministic (no DOM, no wall-clock timers, no `Math.random`), separated cleanly from rendering (`view/`), WebGL2 shaders (`view/gl/`), and browser shell (`page/`).

## 2. Pixel Forge V2 (Deterministic 32-Bit Sprite Pipeline)

Every boss, Pack Boss Captain, breakable boss trophy, biome monster, spell construct, and hero tree passes through an automated Pillow + Oklab pipeline:
- **Sub-pixel grid phase alignment:** Finds the optimal virtual pixel phase before downsampling so edges stay razor-sharp instead of turning muddy.
- **Inner-core median sampling:** Samples the inner 45% core of each virtual pixel cell rather than averaging across anti-aliased fringes.
- **Palette & alpha hygiene:** Replaces pure black `#000000` with deep plum-ink (`#161024`), strips soft semi-transparent edge crusts to strict binary alpha, and audits every atlas for zero pure-black and zero soft-alpha leaks.
- **Paired emissive glow atlases:** Companion emissive sheets drive selective WebGL2 bloom on boss eyes, crowns, spell cores, and breakable parts without blooming the whole sprite.

## 3. Pixel-Locked WebGL2 + Canvas 2D Dual Renderer

Last Star emits a single sorted display list each frame that renders identically on WebGL2 and a zero-WebGL Canvas 2D fallback:
- **Pixel-locked orthographic camera:** Keeps world texels aligned to screen pixels during camera pans, zoom punches, and screen shake (inspired by MIT-licensed [Cinderwatch](https://github.com/kevintngo/cinderwatch)).
- **3D dome + Sobel normal-mapped cel lighting:** Synthesizes a 3D dome + Sobel normal map directly from 2D pixel sprites for 3-band hue-shifted sun/moon cel relief (warm golden highlights, cool indigo shadows) plus stepped 4-light dynamic spell wrap.
- **Foot-anchored GPU squash-and-stretch:** Packs squash factors into existing vertex attributes so jumps, cast windups, slash lunges, and hit recoils preserve volume while staying anchored to the ground — and collapse cleanly to zero under `prefers-reduced-motion`.
- **Bayer 4×4 X-Ray occlusion:** When tall foreground canopies, arches, overpasses, or cover walls stand in front of a hero, a bitwise Bayer 4×4 radial cutout reveals the silhouette underneath.
- **Unified 8-FPS stepped water:** Water caustics, sun bands, wave glints, and sprite reflections quantize cleanly to 8 FPS so water feels hand-animated rather than smoothly interpolated.
- **Dark-backed HDR combat VFX, alpha erosion & Mode 6 inhale rings:** Curved crescent slash ribbons and elemental/Boss threat beams render a `NormalBlending` saturated dark-ink under-sheath before soft-knee clamped `AdditiveBlending` HDR cores (`1.75–2.08`), dissolving through procedural value noise instead of uniform ghost fades; Boss telegraphs pull energy inward (`r: 0.94 → 0.14`) before snapping out, with persistent crater scars under feet and expanding splash ripples.
- **Post-sprite foreground spark & threat-core pass:** A lightweight instanced pass renders 4-point specular contact cross-stars, dark-ringed crimson/magenta enemy bullet cores, and golden parry glints strictly *after* actor sprites onto the final low-res target while keeping hero silhouettes unobstructed.
- **World-anchored shockwaves, terrain-only stage dim & directional hit-kick:** Screen ripples radiate from projected strike UVs, Super-Flashes cool and dim *only* the terrain before sprites render (zero strobe flicker), and heavy strikes kick the camera along the hit vector.
- **Cross-GPU & finite-light safety:** Shaders enforce `pow(max(x, 0.0), y)` so iOS Safari never produces `NaN` black pixels, dynamic lights/beams guard coordinates with `Number.isFinite`, and adaptive DPR gracefully steps `2.0 → 1.5` after sustained slow frames on mobile GPUs.

## 4. Multi-Height HD-2D Worlds & `?whitebox=1` Clearance Verification

All six acts of Last Star use a deterministic multi-height world planner (`world-decks.js` + `world_decks.rs`) instead of flat single-lane corridors:
- **Walk-over AND walk-under overpasses:** Elevation hysteresis (`surfaceHeightAt(x, y, prevH)`) keeps actors walking cleanly underneath bridges along the lower road while letting them climb ramps onto elevated decks.
- **Vaulted tunnels & elevated overlooks:** Solid side masonry walls prevent sideways clipping while leading to elevated overlooks with one-way cliff hops and floating Star Relics.
- **Live `?whitebox=1` `[B]` route inspector & automated BFS auditor:** Press `B` to visualize decks, ramps, tunnel walls, warm/cool zone lights, and walkable corridors; CI validates all 6 acts across multiple seeds for zero blocked routes or bridge/chest overlaps.

## 5. Pure-2D Living Worlds (Zero 3D Engine)

Used on the homepage lookout, Jade Gold Valley, and interactive essays:
- **2.5D voxel sprite stacking:** Draw flat 2D slice layers stacked upward with `1 px` vertical offsets and subtle rotational yaw to turn tiny slice sheets into rotating lighthouses, windmills, shrines, and campfires.
- **Unified vector wind field + strict water mask:** One analytic wind field bends grass blades and pushes water ripples while a strict binary shoreline mask prevents grass from growing in water or ripples from leaking onto soil.
- **Soft-compressed firelight + world-locked Bayer dither:** Irradiance compresses smoothly via `V = m / (1 + 0.68m)` so lanterns glow warm honey-gold instead of blowing out to flat white, stepped through a world-locked Bayer matrix so dither never swims during camera pans.
- **360-degree indexed panorama ring:** Continuous looping horizon stitched from painted panoramas (`2146×188`, `127 KB`) with geometric medoid downsampling.

## 6. 20-Module `#![no_std]` Rust/WASM Compute Core

Hot simulation and rendering kernels compile into a single `109.4 KB` `#![no_std]` WebAssembly binary (`wasm32-unknown-unknown`, zero allocator, static `.bss` scratch buffers, zero external crates):
- **20 accelerated domains:** Deterministic RNG + 512 KB PBR detail baker, 32°/36° isometric projection + frustum culling, terrain hills & RGBA heightmap baker, crowd separation & swept collisions, combo/damage/spring math, debris stepper & isometric draw sorter, 10 procedural WebAudio PCM foley clips, sprite occlusion, camera/boss steering, cover/projectile/pickup batches, 2,560-slot 3D BattleFX particles, FBM3 terrain & ledge shading, monster timers, Sekiro telegraph/parry geometry, homing bolt kinematics, 16-direction auto-brain escape solver, multi-height world decks, pack AI cover-seeking, bowling destructibles, and deterministic road splines.
- **Bit-exact JS fallback & 19 ms iOS Safari boot:** Every module ships an identical JS fallback verified bit-for-bit in tests; a 1-line inline `<head>` `fetch()` promise avoids Safari's `<link rel="preload" as="fetch">` double-download bug and brings WASM online in `19 ms` on WebKit.

## 7. Making Pixels Feel Alive & Dynamic Audio Choreography

- **Mark Ferrari 12 Hz integer color cycling:** Stepped palette swaps animate waterfalls, lava, and shimmer without frame-blending artifacts.
- **Procedural gait physics, whole-pixel shear & closed-form springs:** Raised-cosine walk cycles, analytical zero-allocation springs, and spinning physical breakable boss part trophies.
- **Layered PCM foley + `"Silence Before the Drop"`:** A 200 ms gain dip paired with a 520 Hz lowpass sweep before lethal boss cataclysms, arena shatters, and 2-player tag-team finishers, followed by a frame-0 sub-bass boom and mobile haptic pulse.

## 8. Accessibility & Verification Discipline

Every published page is tested across:
- Keyboard-only navigation and play
- Screen-reader headings and landmarks
- `prefers-reduced-motion` (disables camera shake, squash, and background drift)
- Storage-denied browsers (in-memory fallback without crashes)
- WebGL disabled (Canvas 2D renderer) and JavaScript disabled (static galleries and readable essays)
- Minimum `44 px` touch targets across phone (`390×844`, iPhone 18 Pro Max `440×956` @ 3× AppleWebKit) through desktop and 4K viewports
- Executable CI guardrails (`lint`, HTML validation, asset stamps, 20/20 WASM parity, 6/6 Act completion bots, 693-link integrity check, and 30-shot AppleWebKit visual review)
