// game_feel_kit.mjs — Pure, zero-dependency math helpers for living pixel worlds.
// Runs identically in Node 22 or any browser. Run `node examples/math/game_feel_kit.mjs` to self-test.
// Closed-form spring integrator & Blinn-Phong glint adapted from pixelcore (MIT License, Copyright 2026 Shikhar).

const TAU = Math.PI * 2;
const SPRING_OUT = new Float64Array(2);

// 4x4 Bayer ordered dithering matrix (world-locked so panning never crawls).
export const BAYER4 = Object.freeze([
  0,  8,  2, 10,
  12, 4, 14,  6,
  3, 11,  1,  9,
  15, 7, 13,  5,
]);

// 1. Soft-compressed firelight: prevents flat white clipping so highlights shift honey-gold.
export const softLight = m => (m <= 0 ? 0 : m / (1 + 0.68 * m));

// 2. World-locked 4x4 Bayer threshold in [0..1).
export const worldBayer = (wx, wy) =>
  (BAYER4[(((wy | 0) & 3) << 2) | ((wx | 0) & 3)] + 0.5) / 16;

// 3. Physical depth sort key for 32-degree elevation (zero positive dust bias).
export const COS_E = 0.848;
export const SIN_E = 0.530;
export const depthKey = (y, z) => y * COS_E + z * SIN_E;

// 4. Mark Ferrari 12 Hz integer color-ring rotation (exact modulo, zero negative wrap bugs).
export const CYCLE_STEPS_PER_SEC = 12;
export function cycleIndex(start, ring, step) {
  const r = Math.max(1, ring | 0);
  const s = (((step | 0) % r) + r) % r;
  return ((((start | 0) + r - s) % r) + r) % r;
}

// 5. Tuned closed-form damped spring presets (unconditionally stable for any dt).
export const SPRING = Object.freeze({
  squash: Object.freeze({ f: 7.5, z: 0.36 }),
  whip:   Object.freeze({ f: 11.0, z: 0.55 }),
  lift:   Object.freeze({ f: 10.0, z: 0.62 }),
  kick:   Object.freeze({ f: 9.5, z: 0.44 }),
  bump:   Object.freeze({ f: 12.0, z: 0.32 }),
  pop:    Object.freeze({ f: 8.5, z: 0.38 }),
});

function integrateSpring(y, v, f, z, dt) {
  if (!(f > 0) || !(dt > 0)) { SPRING_OUT[0] = y; SPRING_OUT[1] = v; return; }
  const w = TAU * f;
  if (z < 0) z = 0;
  if (z < 0.9999) {
    const a = z * w;
    const wd = w * Math.sqrt(1 - z * z);
    const e = Math.exp(-a * dt);
    const c = Math.cos(wd * dt), s = Math.sin(wd * dt);
    SPRING_OUT[0] = e * (y * c + ((v + a * y) / wd) * s);
    SPRING_OUT[1] = e * (v * c - ((a * v + w * w * y) / wd) * s);
  } else if (z < 1.0001) {
    const e = Math.exp(-w * dt);
    const k = v + w * y;
    SPRING_OUT[0] = e * (y + k * dt);
    SPRING_OUT[1] = e * (v - w * k * dt);
  } else {
    const q = w * Math.sqrt(z * z - 1);
    const r1 = -w * z + q, r2 = -w * z - q;
    const c1 = (v - r2 * y) / (r1 - r2), c2 = y - c1;
    const e1 = Math.exp(r1 * dt), e2 = Math.exp(r2 * dt);
    SPRING_OUT[0] = c1 * e1 + c2 * e2;
    SPRING_OUT[1] = c1 * r1 * e1 + c2 * r2 * e2;
  }
}

export function springStep(state, target, f, z, dt) {
  integrateSpring(state.x - target, state.v, f, z, dt);
  state.x = target + SPRING_OUT[0];
  state.v = SPRING_OUT[1];
  return state.x;
}

export function springTo(state, target, preset, dt) {
  return springStep(state, target, preset.f, preset.z, dt);
}

// 6. Blinn-Phong highlight strength (0..1) for a unit normal under key light.
export function glintStrength(nx, ny, nz, lx, ly, lz, sharp = 14) {
  if (nx * lx + ny * ly + nz * lz <= 0) return 0;
  let hx = lx, hy = ly, hz = lz + 1;
  const hl = Math.hypot(hx, hy, hz) || 1;
  hx /= hl; hy /= hl; hz /= hl;
  const d = nx * hx + ny * hy + nz * hz;
  return d <= 0 ? 0 : Math.pow(d, sharp);
}

// 7. C1 raised-cosine stride arc: quadrupeds get snappy push-off; bipeds get smoothstep weight.
export function strideArc(stepPhase, quadruped = false) {
  const s = 0.5 - 0.5 * Math.cos(stepPhase * TAU);
  return quadruped ? Math.pow(s, 0.85) : s * s * (3 - 2 * s);
}

// 8. Geometric medoid color selector (never invents blended intermediate colors!).
export function geometricMedoid(rgbSamples) {
  let best = rgbSamples[0], bestDist = Infinity;
  for (let i = 0; i < rgbSamples.length; i++) {
    const a = rgbSamples[i];
    let dist = 0;
    for (let j = 0; j < rgbSamples.length; j++) {
      const b = rgbSamples[j];
      dist += Math.abs(a[0] - b[0]) + Math.abs(a[1] - b[1]) + Math.abs(a[2] - b[2]);
    }
    if (dist < bestDist) { bestDist = dist; best = a; }
  }
  return best;
}

// Self-test when invoked directly via `node examples/math/game_feel_kit.mjs`
if (typeof process !== 'undefined' && process.argv[1] && process.argv[1].endsWith('game_feel_kit.mjs')) {
  const assert = (cond, msg) => { if (!cond) throw new Error('FAIL: ' + msg); };

  // Soft light saturates cleanly below 1/0.68 without clipping to 1.0 early
  assert(softLight(0) === 0, 'softLight(0)');
  assert(softLight(1) > 0.58 && softLight(1) < 0.61, 'softLight(1)');
  assert(softLight(100) < 1.5, 'softLight asymptotic shoulder');

  // World Bayer stays in (0, 1) and tiles every 4 px
  assert(worldBayer(1, 2) === worldBayer(5, 6), 'worldBayer 4x4 period');

  // Integer color cycling wraps cleanly for negative and large steps
  assert(cycleIndex(0, 8, 1) === 7, 'cycleIndex step +1');
  assert(cycleIndex(3, 8, -2) === 5, 'cycleIndex negative step');

  // Closed-form spring survives a huge 5-second tab-switch dt without exploding
  const sp = { x: 0, v: 25 };
  springTo(sp, 1, SPRING.squash, 5.0);
  assert(Number.isFinite(sp.x) && Math.abs(sp.x - 1) < 1e-4, 'closed-form spring huge dt');

  // Geometric medoid ignores an outlier without blending
  const med = geometricMedoid([[22, 16, 36], [22, 16, 36], [24, 18, 38], [255, 0, 255]]);
  assert(med[0] === 22 && med[1] === 16 && med[2] === 36, 'geometricMedoid rejects magenta outlier');

  // Stride arc is 0 at contact and 1 at mid-stride apex
  assert(Math.abs(strideArc(0, false)) < 1e-9, 'strideArc contact');
  assert(Math.abs(strideArc(0.5, true) - 1) < 1e-9, 'strideArc apex');

  console.log('game_feel_kit.mjs: all assertions passed');
}
