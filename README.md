# Living Pixel Worlds

I build browser games, pixel-art galleries, manga artbooks, interactive pixel labs, and visual engineering handbooks on [jonathangu.com](https://www.jonathangu.com/) (also mirrored on [Fly.io](https://jonathangu-site.fly.dev/)). Everything runs on static HTML, CSS, ES modules, Canvas 2D, and WebGL2 — no bundler, no external CDNs, no accounts, and no paywalls.

This repository is the public list of everything you can play, browse, inspect, and borrow.

## Contents

- [Playable browser games](#playable-browser-games) — full details & Boss Vault links in [GAMES.md](GAMES.md)
- [Art galleries, sprite forge & manga](#art-galleries-sprite-forge--manga) — full exhibit guide in [ART_AND_GALLERIES.md](ART_AND_GALLERIES.md)
- [Tips, tricks & war stories](#tips-tricks--runnable-examples) — complete playbook in [TIPS_AND_TRICKS.md](TIPS_AND_TRICKS.md) + standalone code in [`examples/`](examples/)
- [Interactive pixel labs & handbooks](#interactive-pixel-labs--handbooks) — live canvas demos you can drag and tweak in the browser
- [Visual & game-engine craft](#visual--game-engine-craft) — architecture summary in [CRAFT.md](CRAFT.md)
- [Open-source pixel art & game-dev resources](#open-source-pixel-art--game-dev-resources) — curated repos, talks, editors, and palette lists in [RESOURCES.md](RESOURCES.md)

---

## Playable browser games

| Project | What it is | Play & links |
| --- | --- | --- |
| **Last Star** | Two-thumb pixel-art action RPG across 6 multi-height HD-2D lands (walk-over/walk-under bridges, vaulted tunnels, elevated overlooks, `?whitebox=1` route inspector) with 5 playable family heroes, reactive Sekiro-style `SLASH` parry (crimson-to-gold telegraphs, 3-chain counters), seamless scripted chapter rides (River Jet-Skiff, Star-Runner, Family Star-Ship), 18 signature encounter rooms, 12 full-res animated bosses with 8 sculpted Battlefield Twists and 4× one-way tactical cover bulwarks, 6 Pack Boss Captains, 8 breakable boss part trophies, a 20-module `#![no_std]` Rust/WASM compute core, Movie Mode, 2-Player Co-op, Daily Runs, Boss Rush, and an interactive 12-Boss Vault. | [Play Last Star](https://www.jonathangu.com/last-star/) · [12-Boss Vault](https://www.jonathangu.com/last-star/?vault=open) · [White-Box Inspector](https://www.jonathangu.com/last-star/?whitebox=1) · [Daily Run](https://www.jonathangu.com/last-star/?daily) · [Boss Rush](https://www.jonathangu.com/last-star/?rush=1) |
| **Jade Gold Valley** | Living 16-bit mountain tea town strategy game across 3 panorama wings, 4 seasons, and 5 weather states. Build 12 structures on terraced hillside plots, trigger 10 spatial adjacency synergies, and watch autonomous Pickers, Artisans, Servers, and ferry travelers run your valley. | [Play Jade Gold Valley](https://www.jonathangu.com/jade-gold-tea/) |
| **Star Weave** | Cozy Star-Gecko spatial puzzle game across 6 lands with 180 campaign levels, 8 jewel colors, 10 elemental combos plus 3 jewel synergies, 5 earnable helpers, Daily Classic and Daily Hard puzzles, Endless mode, and spoiler-free emoji share receipts. | [Play Star Weave](https://www.jonathangu.com/star-weave/) |
| **Priced In** | Trivia and probability-betting party game. Everyone guesses a number, the guesses become a live odds board, and you bet on whoever you think is closest without going over. | [Play Priced In](https://www.jonathangu.com/pricedin/) |
| **PongApp** | Four-wall multiplayer Pong with AI opponents, skills, and power-ups. | [Play PongApp](https://www.jonathangu.com/pongapp/) · [Source](https://github.com/jonathangu/pongapp) |
| **Living Homepage Lookout** | Continuous 360-degree indexed panorama with a playable 12-boss sparring meadow (featuring live **Parry Counter**, sculpted Boss Battlefield Twists, and breakable boss parts), embedded Jade Gold Valley, and a 5-tab zero-JS Pixel Forge Pavilion right on the front page. | [Visit jonathangu.com](https://www.jonathangu.com/) · [Pixel Forge Pavilion](https://www.jonathangu.com/#pixel-forge-drawer) |

### Jump straight into any of the 12 Last Star bosses

Every Summit Boss and Mid-Boss has a direct Boss Vault link. You can also append `&preset=starlight|inferno|froststorm|thunderclap` or `&hard=1` to any URL below.

| Act | Land | Summit Boss | Mid-Boss |
| --- | --- | --- | --- |
| Act I | Sunlit Bay | [The Crab King](https://www.jonathangu.com/last-star/?vault=crabking) | [Captain Reefback](https://www.jonathangu.com/last-star/?vault=reefback) |
| Act II | Lantern Marsh | [The Kraken](https://www.jonathangu.com/last-star/?vault=kraken) | [Mire Toad King](https://www.jonathangu.com/last-star/?vault=toadking) |
| Act III | Ember Canyon | [Rock Colossus](https://www.jonathangu.com/last-star/?vault=colossus) | [Scorchwing](https://www.jonathangu.com/last-star/?vault=scorchwing) |
| Act IV | Frost Moon | [The Jackal](https://www.jonathangu.com/last-star/?vault=jackal) | [Glacier Wyrm](https://www.jonathangu.com/last-star/?vault=wyrm) |
| Act V | The Dark Citadel | [The Dark Lord](https://www.jonathangu.com/last-star/?vault=lord) | [Iron Forge](https://www.jonathangu.com/last-star/?vault=forge) |
| Act VI | The True Darkness | [The Eclipse](https://www.jonathangu.com/last-star/?vault=eclipse) | [Star Devourer](https://www.jonathangu.com/last-star/?vault=star_devourer) |

See [GAMES.md](GAMES.md) for all modes, two-thumb reactive parry mechanics, scripted chapter rides, Boss Battlefield Twists, Jade Gold Valley synergies, and Star Weave mechanics.

---

## Art galleries, sprite forge & manga

All galleries work with zero JavaScript required (CSS radio filters and native full-size links).

- **[Last Star Pixel Forge & Top 50 Art Gallery](https://www.jonathangu.com/last-star/gallery/)**
  - [From Plate to Pixel: 4-Frame Sculpted Rides, Boss Gauntlet & Frigate](https://www.jonathangu.com/last-star/gallery/#plate-to-pixel) — Live 4-frame loops for the Family Star-Ship, River Jet-Skiff, Star-Runner Mount, Eclipse Astral Gauntlet, and Void Star-Frigate alongside their manga key plates.
  - [Pixel Forge V2 Showcase](https://www.jonathangu.com/last-star/gallery/#pixel-forge) — All 12 animated 4-frame 128×128 HD bosses, 8 Boss Battlefield Twists, 5 animated 4-frame PoE2 world constructs, 5 one-way biome cover bulwarks, 8 animated 2-frame signature enemy archetypes, 94 unified Page 7 world/spell/twist assets (lossless WebP), and 26 voxel-baked 2.5D sprite-stacked monuments.
  - [6 HD Pack Boss Captains & 8 Breakable Boss Part Trophies](https://www.jonathangu.com/last-star/gallery/#captains-parts) — Animated 92×92 4-frame act captains and the 8 physical trophies that snap off bosses mid-fight.
  - [Top 50 Curated Artworks](https://www.jonathangu.com/last-star/gallery/#gallery-50) — Filterable curated plates across bosses, combat moments, samurai impact frames, and worlds with full-size lightboxes.
- **[Last Star Manga Artbook](https://www.jonathangu.com/manga/)** — Top 30 full-page multi-panel manga spreads across all six acts, five heroes, and bosses, each with its place in the story and the prompt that built it.
- **[Homepage Pixel Forge Pavilion](https://www.jonathangu.com/#pixel-forge-drawer)** — Compact 5-tab interactive sprite pavilion (`Bosses`, `Captains & Parts`, `Rides & Twists`, `World & Spells`, `2.5D Stacks`) with direct links into each Boss Vault fight.

See [ART_AND_GALLERIES.md](ART_AND_GALLERIES.md) for the complete catalog of every exhibit and sprite group.

---

## Tips, tricks & runnable examples

Want to see *how* we actually make the art and games — including every formula, shader, pipeline trick, Rust/WASM pattern, and bug we fixed along the way?

- **[TIPS_AND_TRICKS.md](TIPS_AND_TRICKS.md)** — Our full field guide across 12 areas:
  - **Pixel art & sprite pipelines:** Geometric medoid downsampling (zero invented colors), sub-pixel grid phase alignment + inner-45% median extraction, Oklab hue-shifted 32-bit palettes (`#161024` ink floor, zero pure black), `#FF00FF` border flood-fill, selective emissive bloom masks, 5× grayscale FX compression, and automated anti-slop atlas audits.
  - **Pure-2D living worlds & Multi-Height HD-2D architecture:** `384×216` integer canvas, 2.5D horizontal-slice voxel stacking, unified vector wind field + strict shoreline mask, soft-compressed honey-gold firelight `V = m / (1 + 0.68m)` + world-locked 4×4 Bayer dither, walk-over/walk-under bridges (`surfaceHeightAt`), `?whitebox=1` `[B]` live inspector, and automated multi-seed BFS clearance audits.
  - **WebGL2 pixel-art & combat VFX shaders:** Synthesized 3D dome + Sobel normal-mapped cel lighting on flat 2D sprites, foot-anchored volume-preserving GPU squash-and-stretch with analytical 2×2 pixel-art AA, bitwise Bayer 4×4 X-Ray foreground occlusion, 8-FPS stepped water, dark-backing ink contrast sandwiches, alpha-eroded beams/slashes, Mode 6 inhale rings, post-sprite foreground contact cross-stars & threat cores, and iOS Safari-safe `pow(max(x, 0.0), y)`.
  - **20-Module `#![no_std]` Rust/WASM engine & iOS Safari boot:** Zero-GC static `.bss` scratch buffers (`109.4 KB`), bit-exact JS fallback parity, and replacing Safari's double-fetching `<link rel="preload" as="fetch">` with a 1-line `<head>` `fetch()` promise (`254 ms → 19 ms` WebKit cold boot).
  - **Two-Thumb Sekiro Parry, Boss Twists, Audio & Game Design:** Two-color crimson-to-gold telegraphs, anti-mash recovery escalation, 3-chain parry refunds, 8 sculpted Boss Battlefield Twists, 4× one-way tactical cover, 18 signature encounter rooms, `"Silence Before the Drop"` WebAudio choreography, and our 20-item war-story ledger.
- **[`examples/`](examples/)** — Standalone, zero-bundler code you can run or drop straight into your own projects:
  - **[Pure-2D Living World Demo](examples/pure-2d-living-world/index.html)** — Single-file HTML5 Canvas 2D scene (`384×216`) with rotating 16-slice voxel shrine (live `1.00×` → `2.15×` slice-gap slider), unified wind field + water mask, Bayer honey-gold firelight toggle, and 12 Hz color cycling.
  - **[Pixel Forge V2 Reference Script](examples/pixel-forge/pixel_forge_minimal.py)** — Standalone Pillow script implementing sub-pixel grid lock, Oklab palette mapping, magenta flood-fill, selective emissive mask extraction, and anti-slop audit (`--self-test`).
  - **[Game Feel Math Kit](examples/math/game_feel_kit.mjs)** — Zero-dependency ES module (Node 22 + browser) with closed-form springs, `softLight`, `worldBayer`, `cycleIndex`, `strideArc`, and `geometricMedoid`.
  - **[Multi-Height HD-2D Surface & BFS Clearance Solver](examples/math/hd2d_surface_height.mjs)** — Zero-dependency ES module for walk-over/walk-under bridges, tunnel walls, one-way cliff hops, and automated BFS route validation.
  - **[Two-Thumb Sekiro Reactive Parry FSM](examples/math/reactive_parry_fsm.mjs)** — Zero-dependency ES module implementing crimson-to-gold telegraphs, 0.00s parry cooldown refunds, 3-chain counters, anti-mash escalation, and a built-in `mash_bot` vs `parry_bot` test harness.
  - **[WebGL2 Pixel-Art Shader Recipes](examples/shaders/pixel_art_tricks.glsl)** — Copy-paste GLSL ES 3.00 functions for X-Ray cutouts, foot squash + pixel AA, dome + Sobel cel shading, and 8-FPS water glints.
  - **[WebGL2 Combat VFX Shader Kit](examples/shaders/combat-vfx/)** — Five standalone GLSL ES 3.00 shaders for dark-backed crescent slashes, elemental/Boss threat beams, Mode 6 inhale & eroded rings, foreground contact cross-stars & dark-ringed enemy bullet cores, terrain-only stage dim, and world-anchored shockwaves.
  - **[Silence Before the Drop Audio Helper](examples/audio/silence_before_the_drop.mjs)** — Standalone WebAudio lowpass sweep, sub-bass drop, voice cap, and haptic helper.

---

## Interactive pixel labs & handbooks

Two long-form engineering writeups with live interactive canvas exhibits embedded directly in the pages:

- **[Building Living Pixel Worlds on the Open Web](https://www.jonathangu.com/writing/visual-craft-handbook/)** ([raw Markdown](https://www.jonathangu.com/writing/visual-craft-handbook/handbook.md))
  Nine chapters covering zero-bundler static architecture, 360-degree indexed panoramas, pure-2D wind fields and sprite stacking, offline art pipelines, Mark Ferrari 12 Hz color cycling, procedural gait physics, Last Star's pixel-locked WebGL2 + Canvas 2D engine, companion game design, and machine-enforced guardrails — with five live interactive exhibits:
  1. [Pure-2D Sprite Stacking + Unified Wind-Field Water Mask](https://www.jonathangu.com/writing/visual-craft-handbook/#fig-world)
  2. [2146×188 Indexed 360-Degree Vista Ring (127 KB)](https://www.jonathangu.com/writing/visual-craft-handbook/#fig-vista)
  3. [12 Hz Integer Color Cycling + Procedural Gait Shear](https://www.jonathangu.com/writing/visual-craft-handbook/#fig-motion)
  4. [Soft-Compressed Firelight vs. Raw Additive Blowout](https://www.jonathangu.com/writing/visual-craft-handbook/#fig-light)
  5. [Closed-Form Analytical Spring Integrator](https://www.jonathangu.com/writing/visual-craft-handbook/#fig-spring)
- **[Pure 2D Pixel Worlds, Zero 3D Engine](https://www.jonathangu.com/writing/pure-2d-pixel-worlds/)**
  How rotating voxel props, wind-driven grass, masked water ripples, and honey-gold Bayer firelight run on plain 2D canvas without a 3D mesh engine — with three live interactive labs:
  1. [Pure 2D Sprite Stacking Slice Explorer](https://www.jonathangu.com/writing/pure-2d-pixel-worlds/#fig-stack)
  2. [Unified Wind Field & Strict Water Mask](https://www.jonathangu.com/writing/pure-2d-pixel-worlds/#fig-wind)
  3. [Soft Firelight Compression & World-Locked Bayer Dither](https://www.jonathangu.com/writing/pure-2d-pixel-worlds/#fig-light)

---

## Visual & game-engine craft

A few of the techniques documented in [CRAFT.md](CRAFT.md):

- **Pixel Forge V2 (deterministic Oklab sprite pipeline):** Sub-pixel grid phase alignment, inner-core 45% median sampling, zero pure black (`#161024` floor), strict binary alpha, and paired emissive glow atlases for selective WebGL2 bloom.
- **20-module `#![no_std]` Rust/WASM compute core (`109.4 KB`):** Zero-GC static `.bss` scratch buffers accelerating terrain heightmaps, 32°/36° projection, crowd physics, 2,560-slot 3D BattleFX, procedural WebAudio PCM foley, multi-height world decks, pack AI, and bowling destructibles — booting in `19 ms` on iOS Safari via single-fetch head prefetch with bit-exact JS fallback parity.
- **Multi-height HD-2D worlds & `?whitebox=1` clearance gate:** Walk-over/walk-under bridges, vaulted tunnels with solid side walls, elevated overlooks with one-way hops, warm-vs-cool zone lighting, and automated multi-seed BFS path verification.
- **3D dome + Sobel normal-mapped cel lighting & Bayer 4×4 X-Ray occlusion:** 3-band hue-shifted sun/moon cel shading, foot-anchored GPU squash-and-stretch, bitwise radial X-Ray cutouts under tall canopies/overpasses, and 8-FPS stepped water.
- **Two-Thumb Sekiro Parry & Physical Boss Twists:** Crimson-to-gold telegraphs, instant-refund 3-chain parries with anti-mash escalation, 8 sculpted Boss Battlefield Twists, 4× one-way tactical cover bulwarks, and spinning breakable boss part trophies.
- **Dynamic audio choreography:** Layered PCM foley, procedural WebAudio synths, and a 200 ms `"Silence Before the Drop"` lowpass sweep before lethal boss cataclysms and 2-player finishers.
- **Every-visitor baselines:** Keyboard play, screen-reader landmarks, reduced motion, storage-denied fallbacks, Canvas 2D fallback when WebGL2 is unavailable, 44 px touch targets, and zero-JS static galleries.

---

## Open-source pixel art & game-dev resources

[RESOURCES.md](RESOURCES.md) collects the verified open-source repositories, talks, shader references, pixel-art editors, palette libraries, and animation guides that shaped these worlds — including pixel-locked Three.js/WebGL pipelines (`cinderwatch`, `three-flatland`), Mark Ferrari color cycling (`canvascycle`, GDC 2016 talk), pure-2D sprite stacking (`sprite-stack-engine`, `AASpriteStacker`, `Shader-Stacker`), and craft tools (`Aseprite`, `Pixelorama`, `LibreSprite`, `Lospec`, `SLYNYRD Pixelblog`).

---

## Links

- Website: [https://www.jonathangu.com/](https://www.jonathangu.com/)
- Mirror: [https://jonathangu-site.fly.dev/](https://jonathangu-site.fly.dev/)
- Writing archive: [https://www.jonathangu.com/writing/](https://www.jonathangu.com/writing/)
- X: [@jongujongu](https://x.com/jongujongu)
