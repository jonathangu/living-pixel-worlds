// elemental-beam.glsl — WebGL2 GLSL 300 es
// Procedural UV-Scrolling Elemental & Boss Threat Plasma Beam with Dark-Backing Ink Sheath + Alpha Erosion.
//
// Render twice sharing the same instanced unit quad (x in [0..1], y in [-0.5..0.5]):
//   Pass 1 (order 40): uInkPass = 1.0, THREE.NormalBlending   — wider (1.28x) saturated dark-ink contrast sheath
//   Pass 2 (order 44): uInkPass = 0.0, THREE.AdditiveBlending — soft-knee clamped HDR plasma core
//
// Element IDs in aColA.w:
//   0 = Star/Celestial | 1 = Fire (braided plasma) | 2 = Ice (faceted prism lance)
//   3 = Lightning (twin crackling Tesla arcs) | 4-5 = Poison/Earth | 6 = DANGER (reserved Boss crimson/magenta chevron laser)

// ======================== VERTEX SHADER ========================
#ifdef VERTEX_SHADER
precision highp float;
in vec2 position;
in vec4 aEndA; // ax, ay, az, width
in vec4 aEndB; // bx, by, bz, alpha
in vec4 aColA; // hotCore.rgb, elemId
in vec4 aColB; // vibrantMid.rgb, phase
in vec4 aInk;  // darkInk.rgb, pad
uniform mat4 uVP;
uniform float uInkPass;
out vec2 vUv;
out float vLen;
flat out vec4 vColA;
flat out vec4 vColB;
flat out vec4 vInk;
flat out float vAlpha;

void main() {
  if (aEndB.w <= 0.005 || aEndA.w <= 0.005) {
    gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
    vUv = vec2(0.0); vLen = 1.0; vColA = vec4(0.0); vColB = vec4(0.0); vInk = vec4(0.0); vAlpha = 0.0;
    return;
  }
  vec3 A = aEndA.xyz, B = aEndB.xyz;
  vec3 ab = B - A;
  float len = max(0.08, length(ab));
  vec3 dir = ab / len;
  vec3 camR = normalize(vec3(uVP[0][0], uVP[1][0], uVP[2][0]));
  vec3 camU = normalize(vec3(uVP[0][1], uVP[1][1], uVP[2][1]));
  vec3 camF = normalize(cross(camR, camU));
  vec3 side = cross(dir, camF);
  float sl = length(side);
  side = sl > 0.001 ? side / sl : camU;
  float wMul = uInkPass > 0.5 ? 1.28 : 1.0;
  float flare = mix(0.84, 1.18, position.x);
  vec3 wp = mix(A, B, position.x) + side * (position.y * aEndA.w * flare * wMul) - camF * (uInkPass > 0.5 ? 0.02 : 0.0);
  vUv = vec2(position.x, position.y * 2.0);
  vLen = len;
  vColA = aColA;
  vColB = aColB;
  vInk = aInk;
  vAlpha = aEndB.w;
  gl_Position = uVP * vec4(wp, 1.0);
}
#endif

// ======================= FRAGMENT SHADER =======================
#ifdef FRAGMENT_SHADER
precision highp float;
uniform float uTime;
uniform float uStill;
uniform float uInkPass;
in vec2 vUv;
in float vLen;
flat in vec4 vColA;
flat in vec4 vColB;
flat in vec4 vInk;
flat in float vAlpha;
out vec4 color;

float hash12(vec2 p) {
  vec3 p3 = fract(vec3(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}
float vnoise(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x),
    mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x),
    f.y
  );
}
float bayer2(vec2 p) {
  int x = int(mod(floor(p.x), 2.0));
  int y = int(mod(floor(p.y), 2.0));
  return float((x ^ y) * 2 + y) * 0.25 + 0.125;
}
vec3 softKnee(vec3 c) {
  float l = max(c.r, max(c.g, c.b));
  return c / (1.0 + max(0.0, l - 1.35) * 0.24);
}

void main() {
  if (vAlpha <= 0.005) discard;
  float u = vUv.x, v = vUv.y, av = abs(v);
  float t = uStill > 0.5 ? 0.0 : uTime;
  float el = vColA.w, ph = vColB.w;

  float endCap = smoothstep(0.0, 0.09, u) * smoothstep(1.0, 0.90, u);
  float along = u * max(1.8, vLen * 1.15);
  float n1 = vnoise(vec2(along * 1.9 - t * 14.5 + ph, v * 2.6 + ph * 0.7));
  float n2 = vnoise(vec2(along * 4.2 - t * 22.0 - ph * 1.3, v * 5.2 - t * 5.0));
  float turb = n1 * 0.65 + n2 * 0.35;

  float shape = 0.0, coreBand = 0.0;
  if (el > 5.5) {
    // DANGER: Boss Threat Laser (jagged warning chevron ribs + roaring crimson/magenta sheath)
    float chev = abs(fract(along * 1.8 - t * 14.0 + av * 0.8) - 0.5) * 2.0;
    float edge = 0.56 + chev * 0.28 + n2 * 0.14;
    shape = (1.0 - smoothstep(edge * 0.42, edge, av)) * endCap;
    coreBand = (1.0 - smoothstep(0.08, 0.30 + chev * 0.08, av)) * endCap;
  } else if (el > 0.5 && el < 1.5) {
    // FIRE: braided plasma flame tongues licking outward
    float wave = sin(along * 3.8 - t * 18.0 + ph) * 0.14;
    float d = abs(v - wave);
    float edge = 0.42 + turb * 0.52;
    shape = (1.0 - smoothstep(edge * 0.45, edge, d)) * endCap;
    coreBand = (1.0 - smoothstep(0.08, 0.28 + n1 * 0.12, d)) * endCap;
  } else if (el > 1.5 && el < 2.5) {
    // ICE: faceted diamond crystal lance
    float rib = abs(fract(along * 1.5 - t * 9.5 + av * 0.65) - 0.5) * 2.0;
    float edge = 0.54 + rib * 0.34;
    shape = (1.0 - smoothstep(edge * 0.52, edge, av)) * endCap;
    coreBand = (1.0 - smoothstep(0.06, 0.26, av)) * endCap * (0.75 + 0.25 * rib);
  } else if (el > 2.5 && el < 3.5) {
    // LIGHTNING: twin crackling Tesla arcs twisting around white-hot plasma shaft
    float arc1 = abs(v - sin(along * 5.4 - t * 28.0 + ph) * 0.44 * (0.5 + 0.5 * n2));
    float arc2 = abs(v + sin(along * 4.6 - t * 24.0 - ph * 2.0) * 0.38);
    float bolt1 = 1.0 - smoothstep(0.06, 0.22, arc1);
    float bolt2 = 1.0 - smoothstep(0.05, 0.18, arc2);
    float shaft = 1.0 - smoothstep(0.18, 0.72, av);
    shape = clamp(max(shaft * 0.65, max(bolt1, bolt2 * 0.85)), 0.0, 1.0) * endCap;
    coreBand = clamp(max(1.0 - smoothstep(0.04, 0.16, av), max(bolt1, bolt2) * 0.82), 0.0, 1.0) * endCap;
  } else {
    // STAR / CELESTIAL: pulsing harmonic energy lance
    float pulse = smoothstep(0.55, 0.96, sin(along * 2.6 - t * 16.0 + ph) * 0.5 + 0.5);
    float edge = 0.46 + turb * 0.36 + pulse * 0.16;
    shape = (1.0 - smoothstep(edge * 0.48, edge, av)) * endCap;
    coreBand = (1.0 - smoothstep(0.07, 0.26 + pulse * 0.10, av)) * endCap;
  }

  float muzzle = (1.0 - smoothstep(0.0, 0.14, u)) * (1.0 - smoothstep(0.0, 0.65, av)) * 0.60;
  float tip = smoothstep(0.84, 0.98, u) * (1.0 - smoothstep(0.0, 0.85, av)) * 0.80;
  shape = clamp(shape + muzzle + tip, 0.0, 1.0);
  coreBand = clamp(coreBand + muzzle * 0.75 + tip * 0.72, 0.0, 1.0);

  // Procedural noise erosion on beam decay
  float erodeCut = clamp((1.0 - vAlpha) * 0.82, 0.0, 0.78);
  shape *= smoothstep(erodeCut, erodeCut + 0.22, shape * 0.72 + turb * 0.42);

  float qShape = floor(shape * 4.0 + bayer2(gl_FragCoord.xy)) / 4.0;
  if (qShape <= 0.04) discard;

  if (uInkPass > 0.5) {
    float inkA = clamp(qShape * 0.72 * min(1.0, vAlpha * 1.25), 0.0, 0.76);
    color = vec4(vInk.rgb, inkA);
    return;
  }

  vec3 rgb = mix(vColB.rgb * 0.88, vColA.rgb, clamp(coreBand * 1.1 + qShape * 0.22, 0.0, 1.0));
  rgb = mix(rgb, vec3(2.22, 2.18, 2.12), smoothstep(0.72, 0.96, coreBand) * 0.62);
  rgb = softKnee(rgb);
  color = vec4(rgb * (0.50 + 0.52 * qShape) * vAlpha, qShape * vAlpha);
}
#endif
