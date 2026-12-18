// dark-backed-slash.glsl — WebGL2 GLSL 300 es
// Curved 3D Sweeping Crescent Slash Ribbon with Dark-Backing Contrast Sandwich & Alpha Erosion.
//
// Render twice sharing the same InstancedBufferGeometry (depthTest: true, depthWrite: false, DoubleSide):
//   Pass 1 (order 39): uInkPass = 1.0, THREE.NormalBlending   — saturated dark-ink blade shadow
//   Pass 2 (order 43): uInkPass = 0.0, THREE.AdditiveBlending — soft-knee clamped HDR razor core
//
// Vertex mesh: strip of (ARC_SEGS + 1) * 2 vertices with position.x in [0..1] along sweep, position.y in [0..1] inner..outer.
// Instanced attributes:
//   aPos  = vec4(cx, cy, cz, rOuter)
//   aSpan = vec4(startAng, sweepAng, rInner, progress01)
//   aColA = vec4(hotCoreRGB, alpha)      // energy-clamped HDR linear ~1.75..2.08
//   aColB = vec4(vibrantMidRGB, seed)
//   aInk  = vec4(darkInkRGB, 1.0)        // deep saturated hue-shifted ink backing

// ======================== VERTEX SHADER ========================
#ifdef VERTEX_SHADER
precision highp float;
in vec2 position;
in vec4 aPos;
in vec4 aSpan;
in vec4 aColA;
in vec4 aColB;
in vec4 aInk;
uniform mat4 uVP;
uniform float uInkPass;
out vec2 vUv;
flat out vec4 vColA;
flat out vec4 vColB;
flat out vec4 vInk;
flat out float vProg;

void main() {
  if (aColA.w <= 0.005 || aPos.w <= 0.05) {
    gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
    vUv = vec2(0.0); vColA = vec4(0.0); vColB = vec4(0.0); vInk = vec4(0.0); vProg = 0.0;
    return;
  }
  float ang = aSpan.x + position.x * aSpan.y;
  float crescent = sin(position.x * 3.14159265) * (0.44 + 0.56 * position.x);
  float rOut = aPos.w * (uInkPass > 0.5 ? 1.08 : 1.0);
  float rIn = mix(rOut * 0.96, aSpan.z * (uInkPass > 0.5 ? 0.90 : 1.0), crescent);
  float r = mix(rIn, rOut, position.y);
  float yOff = uInkPass > 0.5 ? 0.30 : 0.36;
  vec3 wp = vec3(aPos.x + cos(ang) * r, aPos.y + yOff, aPos.z + sin(ang) * r);
  vUv = position;
  vColA = aColA;
  vColB = aColB;
  vInk = aInk;
  vProg = aSpan.w;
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
flat in vec4 vColA;
flat in vec4 vColB;
flat in vec4 vInk;
flat in float vProg;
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
  float alpha = vColA.w;
  if (alpha <= 0.005) discard;
  float u = vUv.x, v = vUv.y;
  float t = uStill > 0.5 ? 0.0 : uTime;
  float streak = vnoise(vec2(u * 11.5 - t * 20.0 + vColB.w, v * 5.2));
  float grain = vnoise(vec2(u * 22.0 + vColB.w * 2.1, v * 9.0 - t * 10.0));

  // Explosive leading cutting edge + procedural noise-eroded dissolution as vProg -> 1
  float lead = smoothstep(0.04, 0.86, u) * smoothstep(1.0, 0.92, u);
  float body = lead * smoothstep(0.0, 0.38 + (1.0 - u) * 0.36, v) * (0.60 + 0.40 * streak);
  float razor = smoothstep(0.70, 0.96, v) * smoothstep(0.24, 0.88, u) * smoothstep(1.0, 0.93, u);
  float erodeThresh = clamp((vProg - 0.22) * 1.18, 0.0, 0.92);
  float erodeNoise = streak * 0.58 + grain * 0.24 + v * 0.36 + u * 0.18;
  float erode = smoothstep(erodeThresh, erodeThresh + 0.22, erodeNoise);

  float val = clamp(max(body * 0.86, razor) * erode, 0.0, 1.0);
  float q = floor(val * 4.0 + bayer2(gl_FragCoord.xy)) / 4.0;
  if (q <= 0.05) discard;

  if (uInkPass > 0.5) {
    float inkA = clamp(q * 0.74 * min(1.0, alpha * 1.25), 0.0, 0.78);
    color = vec4(vInk.rgb, inkA);
    return;
  }

  vec3 rgb = mix(vColB.rgb, vColA.rgb, smoothstep(0.32, 0.84, v));
  rgb = mix(rgb, vec3(2.24, 2.22, 2.18), razor * 0.78);
  rgb = softKnee(rgb);
  color = vec4(rgb * q * alpha, q * alpha);
}
#endif
