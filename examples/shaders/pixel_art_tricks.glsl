// pixel_art_tricks.glsl — WebGL2 GLSL ES 3.00 pixel-art shader recipes from Last Star.
// Drop individual functions into your fragment shader as needed.

// 1. iOS Safari-safe pow(): negative bases produce NaN -> black pixels on Apple GPUs.
float safePow(float x, float y) { return pow(max(x, 0.0), y); }
vec3  safePow3(vec3 c, vec3 y)  { return pow(max(c, vec3(0.0)), y); }

// 2. Fast bitwise 4x4 Bayer ordered dither in [0..1), locked to integer pixel coords `px`.
float bayer4(vec2 px) {
  int x = int(px.x) & 3;
  int y = int(px.y) & 3;
  int i = (y << 2) | x;
  const float B[16] = float[16](
     0.0,  8.0,  2.0, 10.0,
    12.0,  4.0, 14.0,  6.0,
     3.0, 11.0,  1.0,  9.0,
    15.0,  7.0, 13.0,  5.0
  );
  return (B[i] + 0.5) / 16.0;
}

// 3. Radial Bayer 4x4 X-Ray foreground occlusion cutout:
//    Pass up to 4 screen-space hero ellipses uOcc[i] = (cx, cy, rx, ry) + ground depth uOccZ[i].
bool xrayCutout(vec2 px, float spriteGroundY, vec4 uOcc[4], float uOccZ[4]) {
  for (int i = 0; i < 4; i++) {
    if (uOcc[i].z <= 0.5 || spriteGroundY <= uOccZ[i] + 4.0) continue;
    float od = length((px - uOcc[i].xy) / uOcc[i].zw);
    if (od < 1.0 && (1.0 - smoothstep(0.36, 1.0, od)) * 0.86 > bayer4(px)) return true;
  }
  return false;
}

// 4. Foot-anchored volume-preserving GPU squash-and-stretch (sx * sy == 1.0):
//    `q` is pixel offset from top-left of sprite rect; `rectSize` is (w, h); `squash` in [-0.28..0.28].
vec2 applyFootSquash(vec2 q, vec2 rectSize, float squash) {
  float sy = 1.0 + squash;
  float sx = 1.0 / sy;
  q.x = (q.x + 0.5 - rectSize.x * 0.5) / sx + rectSize.x * 0.5 - 0.5;
  q.y = (q.y + 0.5 - rectSize.y) / sy + rectSize.y - 0.5;
  return q;
}

// 5. Analytical 2x2 premultiplied-alpha pixel-art AA filter:
//    Eliminates horizontal row-doubling stripes when squashing or scaling by non-integer `k`.
vec4 samplePixelAA(sampler2D atlas, ivec2 cellBase, ivec2 cellMax, vec2 sf, float k) {
  vec2 size = vec2(cellMax + 1);
  float invW = max(1.0, k);
  float hw = 0.5 / invW;
  vec2 lo = clamp(sf - hw, vec2(0.0), size - 1e-4);
  vec2 hi = clamp(sf + hw - 1e-4, vec2(0.0), size - 1e-4);
  ivec2 i0 = clamp(ivec2(floor(lo)), ivec2(0), cellMax);
  ivec2 i1 = clamp(ivec2(floor(hi)), ivec2(0), cellMax);
  float wx = i1.x > i0.x ? clamp((hi.x - float(i1.x)) * invW, 0.0, 1.0) : 0.0;
  float wy = i1.y > i0.y ? clamp((hi.y - float(i1.y)) * invW, 0.0, 1.0) : 0.0;

  vec4 t00 = texelFetch(atlas, cellBase + ivec2(i0.x, i0.y), 0);
  vec4 t10 = texelFetch(atlas, cellBase + ivec2(i1.x, i0.y), 0);
  vec4 t01 = texelFetch(atlas, cellBase + ivec2(i0.x, i1.y), 0);
  vec4 t11 = texelFetch(atlas, cellBase + ivec2(i1.x, i1.y), 0);

  float w00 = (1.0 - wx) * (1.0 - wy), w10 = wx * (1.0 - wy);
  float w01 = (1.0 - wx) * wy,         w11 = wx * wy;
  vec3 premul = t00.rgb * (t00.a * w00) + t10.rgb * (t10.a * w10)
              + t01.rgb * (t01.a * w01) + t11.rgb * (t11.a * w11);
  float aa = t00.a * w00 + t10.a * w10 + t01.a * w01 + t11.a * w11;
  return aa > 0.36 ? vec4(premul / max(1e-4, aa), smoothstep(0.36, 0.72, aa)) : vec4(0.0);
}

// 6. Synthesized 3D Dome + Sobel pixel-art normal map + 3-band hue-shifted cel shading:
//    Generates sculpted lighting directly from a flat 2D sprite with zero hand-painted normal maps.
vec3 applyPixelCelLighting(
  vec3 rgb, sampler2D atlas, ivec2 base, ivec2 at, ivec2 top, vec2 sunDir, bool flipX
) {
  vec4 sL = at.x > 0     ? texelFetch(atlas, base + at + ivec2(-1,  0), 0) : vec4(0.0);
  vec4 sR = at.x < top.x ? texelFetch(atlas, base + at + ivec2( 1,  0), 0) : vec4(0.0);
  vec4 sU = at.y > 0     ? texelFetch(atlas, base + at + ivec2( 0, -1), 0) : vec4(0.0);
  vec4 sD = at.y < top.y ? texelFetch(atlas, base + at + ivec2( 0,  1), 0) : vec4(0.0);

  vec2 eN = vec2((sR.a < 0.02 ? 1.0 : 0.0) - (sL.a < 0.02 ? 1.0 : 0.0),
                 (sD.a < 0.02 ? 1.0 : 0.0) - (sU.a < 0.02 ? 1.0 : 0.0));
  vec2 iN = vec2(dot(sL.rgb, vec3(0.3, 0.59, 0.11)) * sL.a - dot(sR.rgb, vec3(0.3, 0.59, 0.11)) * sR.a,
                 dot(sU.rgb, vec3(0.3, 0.59, 0.11)) * sU.a - dot(sD.rgb, vec3(0.3, 0.59, 0.11)) * sD.a);
  bool isEdge = dot(eN, eN) > 0.5;
  vec2 uvN = clamp((vec2(at) / max(vec2(1.0), vec2(top))) * 2.0 - 1.0, -1.0, 1.0);
  vec2 dome = vec2(uvN.x * (flipX ? -0.52 : 0.52), uvN.y * 0.44);
  vec2 n2 = isEdge ? normalize(eN) : normalize(iN * 2.1 + dome * 0.46 + vec2(1e-4));
  vec3 N3 = normalize(vec3(n2, isEdge ? 0.38 : 0.76));

  vec2 sd = flipX ? vec2(-sunDir.x, sunDir.y) : sunDir;
  float sl = dot(N3, normalize(vec3(normalize(sd + vec2(1e-4)), 0.54)));
  if (sl > 0.58) {
    // Warm golden highlight stop
    rgb = min(vec3(1.0), rgb * vec3(1.11, 1.07, 0.97) + vec3(0.036, 0.026, 0.008));
  } else if (sl < -0.18) {
    // Cool indigo shadow stop
    rgb *= vec3(0.87, 0.90, 1.02);
  }
  return rgb;
}

// 7. Unified 8-FPS stepped water glint (quantizes smooth time to crisp pixel steps).
float steppedWaterGlint(vec2 px, float uTime, float footX, float reflectionFrac, bool reducedMotion) {
  if (reducedMotion) return 0.0;
  float tStep = floor(uTime * 8.0) / 8.0;
  return step(0.88, sin(px.y * 1.15 + tStep * 4.2 + footX * 2.1)) * (1.0 - reflectionFrac) * 0.16;
}

// 8. ACES filmic tone map + iOS-safe sRGB gamma for low-res HDR pixel post-processing.
vec3 acesToneMapAndGamma(vec3 x) {
  vec3 mapped = (x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14);
  return safePow3(clamp(mapped, 0.0, 1.0), vec3(1.0 / 2.2));
}
