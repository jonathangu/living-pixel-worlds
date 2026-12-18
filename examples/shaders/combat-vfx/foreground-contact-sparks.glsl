// foreground-contact-sparks.glsl — WebGL2 GLSL 300 es
// Post-Sprite Foreground VFX Pass rendered AFTER sprites onto the final low-res target (depthTest: false).
//
// Solves the HD-2D post-process barrier where sprites bypass bloom, without ever covering hero silhouettes:
//   kind 0 = 4-point specular contact impact cross-star (SLASH hits, boss part breaks, heavy finishes)
//   kind 1 = Enemy/Boss threat projectile dark contrast ring (Pass 1) + white-hot crimson/magenta diamond core & wake (Pass 2)
//   kind 2 = Razor 4-point golden-white parry / attack-release glint
//
// Pass 1 (order 1): uInkPass = 1.0, THREE.NormalBlending   — dark contrast ring strictly on kind 1 threats
// Pass 2 (order 2): uInkPass = 0.0, THREE.AdditiveBlending — crisp specular contact stars, threat cores & glints

// ======================== VERTEX SHADER ========================
#ifdef VERTEX_SHADER
precision highp float;
in vec2 position; // -1..1 billboard quad
in vec4 aPos;     // wx, wy, wz, radius
in vec4 aMeta;    // progress01, angleRad, alpha, kind (0, 1, 2)
in vec4 aColA;    // hotCore.rgb, seed
in vec4 aColB;    // rimCol.rgb, pad
uniform mat4 uVP;
uniform float uInkPass;
out vec2 vP;
flat out vec4 vMeta;
flat out vec4 vColA;
flat out vec4 vColB;

void main() {
  if (aMeta.z <= 0.005 || aPos.w <= 0.02 || (uInkPass > 0.5 && abs(aMeta.w - 1.0) > 0.25)) {
    gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
    vP = vec2(0.0); vMeta = vec4(0.0); vColA = vec4(0.0); vColB = vec4(0.0);
    return;
  }
  vec3 camR = normalize(vec3(uVP[0][0], uVP[1][0], uVP[2][0]));
  vec3 camU = normalize(vec3(uVP[0][1], uVP[1][1], uVP[2][1]));
  float scale = uInkPass > 0.5 ? aPos.w * 1.18 : aPos.w;
  vec3 wp = aPos.xyz + (camR * position.x + camU * position.y) * scale;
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
uniform float uInkPass;
in vec2 vP;
flat in vec4 vMeta;
flat in vec4 vColA;
flat in vec4 vColB;
out vec4 color;

float bayer2(vec2 p) {
  int x = int(mod(floor(p.x), 2.0));
  int y = int(mod(floor(p.y), 2.0));
  return float((x ^ y) * 2 + y) * 0.25 + 0.125;
}

void main() {
  float alpha = vMeta.z;
  if (alpha <= 0.005) discard;
  float r = length(vP);
  if (r > 1.0) discard;
  float prog = vMeta.x;
  float ang = vMeta.y;
  float kind = vMeta.w;
  float ca = cos(ang), sa = sin(ang);
  vec2 q = vec2(vP.x * ca + vP.y * sa, -vP.x * sa + vP.y * ca);
  float ax = abs(q.x), ay = abs(q.y);

  if (uInkPass > 0.5) {
    float ring = (1.0 - smoothstep(0.46, 0.72, r)) * smoothstep(0.18, 0.34, r);
    float tail = step(q.x, 0.0) * (1.0 - smoothstep(0.0, 0.36 * (1.0 + q.x), ay)) * smoothstep(-0.95, -0.1, q.x) * 0.65;
    float a = clamp(max(ring, tail), 0.0, 1.0) * alpha * 0.76;
    if (a <= 0.05) discard;
    color = vec4(0.12, 0.01, 0.05, a);
    return;
  }

  float val = 0.0, hot = 0.0;
  if (kind < 0.5) {
    // Kind 0: 4-point specular contact cross-star (mobile-safe polynomial snap, zero pow hazard)
    float inv = max(1.0 - min(1.0, prog * 3.5), 0.0);
    float snap = 1.0 - inv * inv * inv;
    float decay = 1.0 - smoothstep(0.28, 1.0, prog);
    float spikeX = (1.0 - smoothstep(0.0, mix(0.14, 0.05, prog), ay)) * (1.0 - smoothstep(0.0, 0.96 * snap, ax));
    float spikeY = (1.0 - smoothstep(0.0, mix(0.14, 0.05, prog), ax)) * (1.0 - smoothstep(0.0, 0.78 * snap, ay));
    float diag = (1.0 - smoothstep(0.0, 0.09, abs(ax - ay))) * (1.0 - smoothstep(0.0, 0.42 * snap, r)) * 0.75;
    float core = 1.0 - smoothstep(0.0, 0.24 * (1.0 - prog * 0.45), r);
    val = clamp(max(max(spikeX, spikeY), max(diag, core)), 0.0, 1.0) * decay;
    hot = clamp(core + max(spikeX, spikeY) * 0.65, 0.0, 1.0) * decay;
  } else if (kind < 1.5) {
    // Kind 1: Threat projectile white-hot core + crimson/magenta diamond + velocity wake
    float t = uStill > 0.5 ? 0.0 : uTime;
    float pulse = 0.88 + 0.12 * sin(t * 22.0 + vColA.w * 7.0);
    float diam = 1.0 - smoothstep(0.18, 0.54 * pulse, (ax + ay) * 0.85);
    float core = 1.0 - smoothstep(0.0, 0.24 * pulse, r);
    float wake = step(q.x, 0.05) * (1.0 - smoothstep(0.0, 0.26 * clamp(1.0 + q.x, 0.0, 1.0), ay)) * smoothstep(-0.96, 0.0, q.x) * 0.78;
    val = clamp(max(diam, wake), 0.0, 1.0);
    hot = clamp(core + diam * 0.45, 0.0, 1.0);
  } else {
    // Kind 2: Razor 4-point parry / attack-release glint
    float env = sin(clamp(prog, 0.0, 1.0) * 3.14159265);
    float sX = (1.0 - smoothstep(0.0, 0.09, ay)) * (1.0 - smoothstep(0.0, 0.96, ax));
    float sY = (1.0 - smoothstep(0.0, 0.09, ax)) * (1.0 - smoothstep(0.0, 0.96, ay));
    float core = 1.0 - smoothstep(0.0, 0.22, r);
    val = clamp(max(max(sX, sY), core), 0.0, 1.0) * (0.35 + 0.65 * env);
    hot = clamp(core + max(sX, sY) * 0.72, 0.0, 1.0);
  }

  float qv = floor(val * 5.0 + bayer2(gl_FragCoord.xy)) / 5.0;
  if (qv <= 0.04) discard;
  vec3 rgb = mix(vColB.rgb, vColA.rgb, clamp(hot * 1.08, 0.0, 1.0));
  color = vec4(rgb * qv * alpha, qv * alpha);
}
#endif
