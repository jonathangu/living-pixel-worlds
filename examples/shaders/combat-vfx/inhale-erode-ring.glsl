// inhale-erode-ring.glsl — WebGL2 GLSL 300 es
// Ground-Plane Layer-0 Combat Rings: Strictly under all actor feet so hero silhouettes stay sacred.
//
// Modes in aMeta.w:
//   0 = Eroded Nova Shockwave       (expanding crest that fragments along angular value noise)
//   1 = Rotating 8-Point Arcane Seal (sacred geometry summon / domain ring)
//   2 = Eroded Impact Starburst     (sharp radial blast fracture)
//   3 = Construct / Shrine Aura     (gentle breathing perimeter arcs)
//   4 = Persistent Battle Scar      (scorch cracks / frost fissures fading over 6-8s)
//   5 = Water / Snow Splash Ripple  (expanding twin concentric footstep ripples)
//   6 = Inhale Contraction Ring     (anticipation telegraph pulling energy inward r: 0.94 -> 0.14 with converging spokes)

// ======================== VERTEX SHADER ========================
#ifdef VERTEX_SHADER
precision highp float;
in vec2 position; // -1..1 square on ground XZ
in vec4 aPos;     // cx, cy, cz, radius
in vec4 aMeta;    // progress01, thickness, alpha, mode (0..6)
in vec4 aColA;    // hotCore.rgb, seed
in vec4 aColB;    // vibrantMid.rgb, rotSpeed
uniform mat4 uVP;
out vec2 vP;
flat out vec4 vMeta;
flat out vec4 vColA;
flat out vec4 vColB;

void main() {
  if (aMeta.z <= 0.005 || aPos.w <= 0.05) {
    gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
    vP = vec2(0.0); vMeta = vec4(0.0); vColA = vec4(0.0); vColB = vec4(0.0);
    return;
  }
  vec3 wp = vec3(aPos.x + position.x * aPos.w, aPos.y + 0.08, aPos.z + position.y * aPos.w);
  vP = position;
  vMeta = aMeta;
  vColA = aColA;
  vColB = aColB;
  gl_Position = uVP * vec4(wp, 1.0);
}
#endif

// ======================= FRAGMENT SHADER =======================
#ifdef FRAGMENT_SHADER
precision highp float;
uniform float uTime;
uniform float uStill;
in vec2 vP;
flat in vec4 vMeta;
flat in vec4 vColA;
flat in vec4 vColB;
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
  float alpha = vMeta.z;
  if (alpha <= 0.005) discard;
  float r = length(vP);
  if (r > 1.0) discard;
  float t = uStill > 0.5 ? 0.0 : uTime;
  float ang = atan(vP.y, vP.x);
  float prog = vMeta.x;
  float thick = max(0.04, vMeta.y);
  float mode = vMeta.w;
  float seed = vColA.w;
  float rot = t * vColB.w + seed;

  float val = 0.0, hot = 0.0;
  if (mode < 0.5) {
    // Mode 0: Eroded Nova Shockwave
    float nE = vnoise(vec2(ang * 3.2 + seed, r * 4.5 - t * 4.0));
    float spike = sin((ang + rot) * 12.0) * 0.045 + sin((ang - rot * 0.7) * 6.0) * 0.03;
    float outer = 1.0 - smoothstep(0.0, thick, abs(r - (0.88 + spike)));
    float inner = (1.0 - smoothstep(0.0, thick * 1.4, abs(r - 0.66))) * 0.62;
    float rays = smoothstep(0.55, 0.92, sin((ang + rot * 0.5) * 16.0) * 0.5 + 0.5) * smoothstep(0.38, 0.84, r) * smoothstep(0.95, 0.78, r) * 0.40;
    float cut = clamp((prog - 0.30) * 1.15, 0.0, 0.85);
    float erode = smoothstep(cut, cut + 0.24, nE * 0.72 + outer * 0.52);
    val = clamp(max(outer, max(inner, rays)) * erode, 0.0, 1.0);
    hot = outer * erode;
  } else if (mode < 1.5) {
    // Mode 1: Rotating 8-Point Arcane Seal
    float outerR = 1.0 - smoothstep(0.0, thick * 0.85, abs(r - 0.90));
    float midR = (1.0 - smoothstep(0.0, thick * 0.7, abs(r - 0.66))) * 0.72;
    float a8 = mod(ang + rot, 0.78539816) - 0.39269908;
    float starR = 0.66 / max(0.52, cos(a8 * 1.65));
    float star = (1.0 - smoothstep(0.0, thick * 0.75, abs(r - starR))) * step(0.44, r) * step(r, 0.92) * 0.80;
    float ticks = step(0.72, cos((ang - rot * 0.6) * 16.0)) * step(0.76, r) * step(r, 0.88) * 0.56;
    val = clamp(max(max(outerR, midR), max(star, ticks)), 0.0, 1.0);
    hot = max(outerR * 0.88, star * 0.68);
  } else if (mode < 2.5) {
    // Mode 2: Eroded Impact Starburst
    float nB = vnoise(vec2(ang * 4.0 + seed, r * 5.0));
    float burst = 1.0 - smoothstep(0.0, thick * 1.55, abs(r - mix(0.28, 0.88, prog)));
    float rays = smoothstep(0.45, 0.92, cos((ang + seed) * 10.0) * 0.5 + 0.5) * (1.0 - smoothstep(0.18, 0.95, r)) * (1.0 - prog * 0.62);
    float cut = clamp((prog - 0.25) * 1.1, 0.0, 0.82);
    float erode = smoothstep(cut, cut + 0.24, nB * 0.68 + burst * 0.55);
    val = clamp(max(burst, rays * 0.74) * erode, 0.0, 1.0);
    hot = burst * erode;
  } else if (mode < 3.5) {
    // Mode 3: Construct / Shrine Breathing Resonance Aura
    float pulse = 0.84 + 0.06 * sin(t * 4.5 + seed);
    float ring0 = 1.0 - smoothstep(0.0, thick, abs(r - pulse));
    float arcs = step(0.15, sin((ang + rot) * 4.0)) * (1.0 - smoothstep(0.0, thick * 0.8, abs(r - (pulse - 0.14)))) * 0.62;
    val = clamp(max(ring0, arcs), 0.0, 1.0);
    hot = ring0 * 0.72;
  } else if (mode < 4.5) {
    // Mode 4: Persistent Ground Battle Scar
    float nSc = vnoise(vP * 4.8 + vec2(seed * 1.7, seed * 0.9));
    float crack = smoothstep(0.76, 0.96, abs(sin((ang + seed + nSc * 0.55) * 7.0))) * (1.0 - smoothstep(0.12, 0.92, r));
    float rim = (1.0 - smoothstep(0.0, thick * 1.35, abs(r - (0.72 + (nSc - 0.5) * 0.16)))) * 0.62;
    float ember = (1.0 - smoothstep(0.0, 0.45, r)) * (0.45 + 0.35 * sin(t * 3.8 + seed * 2.3)) * (1.0 - prog);
    val = clamp(max(max(crack * 0.86, rim), ember * 0.58), 0.0, 1.0) * (1.0 - prog * prog);
    hot = clamp(crack * 0.7 + ember, 0.0, 1.0) * (1.0 - prog * 0.8);
  } else if (mode < 5.5) {
    // Mode 5: Expanding Footstep Splash Ripple
    float rLead = mix(0.16, 0.92, prog);
    float rTrail = mix(0.06, 0.66, prog);
    float w1 = 1.0 - smoothstep(0.0, thick * 1.15, abs(r - rLead));
    float w2 = (1.0 - smoothstep(0.0, thick * 0.95, abs(r - rTrail))) * 0.55;
    float glint = 0.72 + 0.28 * sin((ang + seed) * 8.0);
    val = clamp(max(w1, w2) * glint, 0.0, 1.0) * (1.0 - prog * prog);
    hot = w1 * (1.0 - prog * 0.5);
  } else {
    // Mode 6: Inhale / Anticipation Contraction Ring (pulls energy inward r: 0.94 -> 0.14)
    float pull = 1.0 - prog * prog;
    float rIn = mix(0.14, 0.94, pull);
    float ringIn = 1.0 - smoothstep(0.0, thick * 1.15, abs(r - rIn));
    float outerGuide = (1.0 - smoothstep(0.0, thick * 0.72, abs(r - 0.94))) * 0.46;
    float spokeWave = smoothstep(0.68, 0.96, cos((ang + seed) * 8.0) * 0.5 + 0.5);
    float spokeTravel = smoothstep(0.0, 0.28, fract(r * 2.2 + t * 3.8 + seed));
    float spokes = spokeWave * spokeTravel * smoothstep(rIn - 0.08, rIn + 0.14, r) * (1.0 - smoothstep(0.84, 0.98, r)) * 0.72;
    val = clamp(max(max(ringIn, outerGuide), spokes), 0.0, 1.0) * (0.45 + 0.55 * prog);
    hot = clamp(ringIn * (0.5 + 0.5 * prog) + spokes * 0.55, 0.0, 1.0);
  }

  float q = floor(val * 4.0 + bayer2(gl_FragCoord.xy)) / 4.0;
  if (q <= 0.05) discard;
  vec3 rgb = softKnee(mix(vColB.rgb, vColA.rgb, clamp(hot * 1.05, 0.0, 1.0)));
  color = vec4(rgb * (0.44 + 0.50 * q) * alpha, q * alpha);
}
#endif
