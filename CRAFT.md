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
- **Bayer 4×4 X-Ray occlusion:** When tall foreground canopies, arches, or cover walls stand in front of a hero or Guardian, a bitwise Bayer 4×4 radial cutout reveals the silhouette underneath.
- **Unified 8-FPS stepped water:** Water caustics, sun bands, wave glints, and sprite reflections quantize cleanly to 8 FPS so water feels hand-animated rather than smoothly interpolated.
- **Pure additive HDR VFX & persistent battle scars:** Curved HDR crescent slash ribbons, towering arrival sky-pillars, crater scars that fade over 6–8 seconds strictly under feet, and expanding footstep splash ripples.
- **Cross-GPU safety:** Shaders enforce `pow(max(x, 0.0), y)` so iOS Safari never produces `NaN` black pixels on slightly negative inputs.

## 4. Pure-2D Living Worlds (Zero 3D Engine)

Used on the homepage lookout, Jade Gold Valley, and interactive essays:
- **2.5D voxel sprite stacking:** Draw flat 2D slice layers stacked upward with `1 px` vertical offsets and subtle rotational yaw to turn tiny slice sheets into rotating lighthouses, windmills, treasure chests, shrines, and campfires.
- **Unified vector wind field + strict water mask:** One analytic wind field bends grass blades and pushes water ripples while a strict binary shoreline mask prevents grass from growing in water or ripples from leaking onto soil.
- **Soft-compressed firelight + world-locked Bayer dither:** Irradiance compresses smoothly via `V = m / (1 + 0.68m)` so lanterns glow warm honey-gold instead of blowing out to flat white, stepped through a world-locked Bayer matrix so dither never swims during camera pans.
- **360-degree indexed panorama ring:** Continuous looping horizon stitched from painted panoramas (`2146×188`, `127 KB`) with geometric medoid downsampling.

## 5. Making Pixels Feel Alive

- **Mark Ferrari 12 Hz integer color cycling:** Stepped palette swaps animate waterfalls, lava, and shimmer without frame-blending artifacts.
- **Procedural gait physics & whole-pixel shear:** Walk cycles combine bounce arcs, stride lean, and whole-pixel shear so compact sprites feel springy and weightful.
- **Closed-form damped springs:** Analytical spring equations run with zero per-frame allocations and never explode on tab switches or variable frame rates.
- **Physical breakable boss parts:** Every Summit Boss and Mid-Boss carries a pulsing crest that breaks off into a spinning physics trophy, ricochets off arena boundaries, bowls through nearby enemies, and stays permanently on the floor.

## 6. Dynamic Audio Choreography

- **Layered PCM foley + WebAudio synths:** Procedural chimes, sub-bass drops, impact crunches, and a recorded JRPG soundtrack with zero external audio streaming services.
- **"Silence Before the Drop":** A 200 ms gain dip paired with a 520 Hz lowpass sweep before lethal boss cataclysms, arena shatters, Guardian arrivals, and 2-player tag-team finishers, followed by a frame-0 sub-bass boom and mobile haptic pulse.

## 7. Accessibility & Verification Discipline

Every published page is tested across:
- Keyboard-only navigation and play
- Screen-reader headings and landmarks
- `prefers-reduced-motion` (disables camera shake, squash, and background drift)
- Storage-denied browsers (in-memory fallback without crashes)
- WebGL disabled (Canvas 2D renderer) and JavaScript disabled (static galleries and readable essays)
- Minimum `44 px` touch targets across phone (`390×844`) through desktop and 4K viewports
- Six-layer automated verification (`lint`, HTML validation, asset stamps, deterministic gameplay bots, Playwright multi-viewport tests, and live visual review)
