# Standalone WebGL2 GLSL 300 es Shader Kit

Clean, self-contained reference shaders extracted directly from **[Last Star](https://www.jonathangu.com/last-star/)**'s live WebGL2 combat engine.

## Pass Order (Why Every Layer Stays Crisp)

```text
1. World & 2.5D Sprite Stacks  ──▶  T.scene (HalfFloat HDR + Depth)
2. Dark-Backing Ink VFX        ──▶  NormalBlending (uInkPass = 1, depthTest: true, depthWrite: false)
3. Additive HDR Combat VFX     ──▶  AdditiveBlending + softKnee() (uInkPass = 0, depthTest: true, depthWrite: false)
4. Atmosphere + Dual Bloom     ──▶  T.final (UnsignedByte low-res pixel buffer + terrain-only Stage Dim)
5. Pixel-Art Actor Sprites     ──▶  T.final (depth-tested against T.scene, unobstructed silhouettes)
6. Foreground Sparks & Cores   ──▶  T.final (depthTest: false; contact cross-stars, threat bullet cores, parry glints)
7. Integer Pixel Upscale       ──▶  Screen (subpixel pan + world-anchored shockwave + focal speedlines)
```

## Included Shaders

| File | Blending | Purpose |
|---|---|---|
| [`dark-backed-slash.glsl`](dark-backed-slash.glsl) | Pass 1 `NormalBlending` · Pass 2 `AdditiveBlending` | Curved 3D crescent melee/spell ribbon with saturated ink shadow, razor leading edge, and procedural noise-eroded tail dissipation. |
| [`elemental-beam.glsl`](elemental-beam.glsl) | Pass 1 `NormalBlending` · Pass 2 `AdditiveBlending` | Procedural UV-scrolling Fire, Ice, Lightning, Star, and reserved Crimson/Magenta `danger` Boss beams with noise-eroded decay and soft-knee HDR clamping. |
| [`inhale-erode-ring.glsl`](inhale-erode-ring.glsl) | `AdditiveBlending` | Ground-plane multi-mode ring shader: Eroded Nova (`0`), Rotating 8-Point Arcane Seal (`1`), Starburst Impact (`2`), Construct Aura (`3`), Persistent Battle Scar (`4`), Splash Ripple (`5`), and Inhale Contraction Ring (`6`). |
| [`foreground-contact-sparks.glsl`](foreground-contact-sparks.glsl) | Pass 1 `NormalBlending` (threat ring) · Pass 2 `AdditiveBlending` | Post-sprite foreground pass: 4-point specular contact cross-star (`kind 0`), dark-ringed crimson/magenta threat bullet diamond core + wake (`kind 1`), and razor parry glint (`kind 2`). |
| [`stage-dim-shockwave.glsl`](stage-dim-shockwave.glsl) | Fullscreen post passes | Terrain-only Super-Flash stage dim + world-anchored screen-space radial shockwave displacement & localized anime focal speedlines. |

## Mobile & Accessibility Notes

- **iOS WebGL2 Safety:** Every shader avoids `pow()` on potentially negative expressions (`pow(max(x, 0.0), y)` or polynomial multiplies) so mobile GPUs never emit black NaN blocks.
- **Bayer 2×2 / 4×4 Quantization:** Ordered dithering locks smooth procedural gradients cleanly into a retro pixel grid without swimming.
- **Reduced Motion:** Passing `uStill = 1.0` freezes animated turbulence and shimmer while preserving instant gameplay readability.
