// stage-dim-shockwave.glsl — GLSL Post-Processing Excerpts
// Two lightweight post-processing techniques that deliver console-grade impact with zero strobe flicker:
//   1. Terrain-Only Super-Flash Stage Dim (runs BEFORE actor sprites & foreground sparks render)
//   2. World-Anchored Pixel-Snapped Shockwave + Localized Anime Focal Speedlines (runs in integer upscaler)

// ======================== 1. TERRAIN-ONLY STAGE DIM (COMP PASS) ========================
// Place inside the world composite shader right before gamma/dither, BEFORE drawing actor sprites.
// uSpot: 0..1 during Guardian CALL / Apex moments; uTension.y: 0..1 during lethal Boss Supers.
vec3 applyTerrainStageDim(vec3 linearTerrainColor, vec2 vUv, float uSpot, float lethalTension) {
  vec2 q = (vUv - 0.5) * vec2(1.0, 0.92);
  float vig = smoothstep(0.9, 0.3, length(q) * 1.25);
  float dimK = max(uSpot * 0.92, lethalTension * 0.78);
  if (dimK > 0.001) {
    // Cool-tinted theater dim on terrain only; actors drawn afterward pop at 100% brightness
    linearTerrainColor *= mix(vec3(1.0), vec3(0.50, 0.54, 0.68) * mix(0.80, 1.04, vig), dimK);
  }
  return linearTerrainColor;
}

// ======================== 2. WORLD-ANCHORED SHOCKWAVE + FOCAL SPEEDLINES ========================
// Place inside the final integer pixel-art upscaler.
// uWave     = vec4(projectedStrikeUvX, projectedStrikeUvY, ringRadius, strengthInLowPixels)
// uFocal    = vec4(projectedStrikeUvX, projectedStrikeUvY, maxRadius, strength01)
// uFocalCol = vec4(accentR, accentG, accentB, bladeAngleRad)
float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }

vec3 sampleUpscaledWithImpact(
  sampler2D tColor,
  vec2 fragCoord,
  float uTop,
  float uScale,
  vec2 uTex,
  vec2 uSub,
  vec2 uOfs,
  vec4 uWave,
  vec4 uFocal,
  vec4 uFocalCol
) {
  vec2 at = vec2(fragCoord.x, uTop - fragCoord.y) / uScale - uSub;
  vec2 baseTex = vec2(floor(at.x), uTex.y - 1.0 - floor(at.y));
  vec2 texel = clamp(baseTex, vec2(0.0), uTex - 1.0) + uOfs;
  vec2 uv0 = floor(at) / max(uTex, vec2(1.0));
  float asp = uTex.x / max(1.0, uTex.y);

  // Pixel-snapped radial displacement centered on the world-projected strike point
  if (uWave.w > 0.01) {
    vec2 dv = uv0 - uWave.xy;
    float dist = length(dv * vec2(asp, 1.0));
    float dd = (dist - uWave.z) * 14.0;
    float band = exp(-dd * dd);
    if (band > 0.08 && dist > 0.001) {
      texel += floor((dv / dist) * band * uWave.w + 0.5);
    }
  }
  texel = clamp(texel, vec2(0.0), uTex - 1.0);
  vec3 c = texture2D(tColor, (texel + 0.5) / uTex).rgb;

  // Localized chromatic split + Bayer-dithered radial anime speedlines strictly around peak strike
  if (uFocal.w > 0.01) {
    vec2 fv = uv0 - uFocal.xy;
    float fd = length(fv * vec2(asp, 1.0));
    if (fd < uFocal.z) {
      float fall = 1.0 - fd / max(0.01, uFocal.z);
      vec2 dir = vec2(cos(uFocalCol.w), sin(uFocalCol.w));
      float ca = floor(1.8 * uFocal.w * fall + 0.5);
      if (ca >= 1.0) {
        vec2 tR = clamp(texel + dir * ca, vec2(0.0), uTex - 1.0);
        vec2 tB = clamp(texel - dir * ca, vec2(0.0), uTex - 1.0);
        c.r = texture2D(tColor, (tR + 0.5) / uTex).r;
        c.b = texture2D(tColor, (tB + 0.5) / uTex).b;
      }
      if (fd > 0.055) {
        float fa = atan(fv.y, fv.x * asp);
        float spoke = sin(fa * 32.0 + uFocalCol.w * 2.0) * sin(fa * 19.0 - 1.3);
        float ringEnv = smoothstep(0.055, 0.11, fd) * fall;
        float cut = step(0.42, spoke) * ringEnv * uFocal.w;
        float b = bayer4(floor(at));
        if (cut > 0.22 + b * 0.25) {
          c = mix(c, spoke > 0.72 ? vec3(1.0) : mix(vec3(0.07, 0.05, 0.11), uFocalCol.rgb, step(0.55, spoke)), 0.72 * uFocal.w);
        }
      }
    }
  }
  return c;
}
