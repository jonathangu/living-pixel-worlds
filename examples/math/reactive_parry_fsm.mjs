// reactive_parry_fsm.mjs
// Standalone Two-Thumb Sekiro Reactive SLASH & Two-Color Threat Telegraph FSM.
// Proves mathematically why anti-mash escalation prevents infinite invulnerability
// while rewarding timed Gold-Glint parries with instant cooldown refunds and 3-chain counters.
// Zero dependencies. Works in Node 22+ and any modern browser.
//
// Run self-test (includes mash_bot vs parry_bot simulation):
//   node examples/math/reactive_parry_fsm.mjs

import assert from 'node:assert/strict';

export const THREAT_PHASE = {
  CRIMSON: 'crimson',       // Danger winding up — do not parry yet
  GOLD_GLINT: 'gold_glint', // Final 0.32s parry window — SLASH to counter & refund!
  STRIKE: 'strike',         // Active hit frame
  EXPIRED: 'expired',
};

const GLINT_WINDOW = 0.32;
const WHIFF_COOLDOWNS = [0.42, 0.85, 1.35]; // Escalates on consecutive dry mashes
const WHIFF_RESET_GAP = 0.90;

/**
 * Evaluate a telegraphed enemy attack's visual color and parry state at `now`.
 * Unparryable heavy attacks stay CRIMSON right up to impact (must dodge or use cover).
 */
export function evaluateThreat(threat, now) {
  const left = threat.impactAt - now;
  if (left <= -0.08) return { phase: THREAT_PHASE.EXPIRED, color: null, parryable: false };
  if (left <= 0) return { phase: THREAT_PHASE.STRIKE, color: '#ff3b5c', parryable: false };
  if (threat.parryable !== false && left <= GLINT_WINDOW) {
    return { phase: THREAT_PHASE.GOLD_GLINT, color: '#ffd86b', parryable: true, timeLeft: +left.toFixed(3) };
  }
  return { phase: THREAT_PHASE.CRIMSON, color: '#ff3b5c', parryable: false, timeLeft: +left.toFixed(3) };
}

export function createSlashState() {
  return {
    cd: 0,
    iframes: 0,
    whiffStreak: 0,
    lastSlashAt: -99,
    parryChain: 0,
    hitstop: 0,
    parries: 0,
    whiffs: 0,
    reflectedOrbs: 0,
  };
}

export function stepSlash(state, dt) {
  state.cd = Math.max(0, state.cd - dt);
  state.iframes = Math.max(0, state.iframes - dt);
  state.hitstop = Math.max(0, state.hitstop - dt);
}

/**
 * Trigger the single right-thumb SLASH button.
 * - If pressed inside a GOLD_GLINT window (or near a deflectable projectile):
 *   executes a PERFECT PARRY with 0.00s cooldown refund, 3-chain scaling, and 65ms hitstop.
 * - If pressed on dry air (whiff / button mashing):
 *   grants a short dash window with escalating anti-mash recovery (0.42s -> 0.85s -> 1.35s).
 */
export function triggerSlash(state, threats, now) {
  if (state.cd > 0) return { outcome: 'locked', cdLeft: +state.cd.toFixed(3) };

  if (now - state.lastSlashAt >= WHIFF_RESET_GAP) {
    state.whiffStreak = 0;
  }
  state.lastSlashAt = now;

  const parryTargets = [];
  for (const th of threats) {
    if (th.parried) continue;
    const ev = evaluateThreat(th, now);
    if (ev.parryable) parryTargets.push(th);
  }

  if (parryTargets.length > 0) {
    for (const th of parryTargets) {
      th.parried = true;
      if (th.isProjectile) state.reflectedOrbs++;
    }
    state.whiffStreak = 0;
    state.cd = 0; // Instant Sekiro refund so multi-hit combos can be 3-chained!
    state.iframes = 0.28;
    state.hitstop = 0.065;
    state.parries++;
    state.parryChain = Math.min(3, state.parryChain + 1);
    const dmgMult = [1.0, 1.8, 2.4, 3.2][state.parryChain];
    return {
      outcome: 'parry',
      chain: state.parryChain,
      dmgMult,
      reflected: parryTargets.filter(t => t.isProjectile).length,
      label: state.parryChain >= 3 ? '3-CHAIN STAR COUNTER!' : 'PERFECT PARRY!',
    };
  }

  // Dry whiff or unparryable dodge: anti-mash escalation kicks in if spammed
  const tier = Math.min(WHIFF_COOLDOWNS.length - 1, state.whiffStreak);
  state.whiffStreak++;
  state.parryChain = 0;
  state.cd = WHIFF_COOLDOWNS[tier];
  state.iframes = tier === 0 ? 0.16 : 0.08; // Spamming shrinks grace window too
  state.whiffs++;
  return {
    outcome: 'dash',
    whiffTier: tier + 1,
    cooldown: state.cd,
  };
}

// --- Self-test: Mash-Bot vs Parry-Bot stress comparison ---
if (import.meta.url === `file://${process.argv[1]}`) {
  const makeWave = () => [
    { id: 1, impactAt: 1.00, parryable: true, isProjectile: true, parried: false },
    { id: 2, impactAt: 1.45, parryable: true, isProjectile: true, parried: false },
    { id: 3, impactAt: 1.90, parryable: true, isProjectile: false, parried: false },
    { id: 4, impactAt: 2.80, parryable: false, isProjectile: false, parried: false }, // Crimson unparryable
  ];

  // Bot A: Blindly mashes SLASH every 0.25s
  const mashState = createSlashState();
  const mashWave = makeWave();
  let mashHitsTaken = 0;
  for (let step = 0; step <= 320; step++) {
    const now = step * 0.01;
    stepSlash(mashState, 0.01);
    if (step % 25 === 0) triggerSlash(mashState, mashWave, now);
    for (const th of mashWave) {
      if (!th.parried && !th.resolved && now >= th.impactAt) {
        th.resolved = true;
        if (mashState.iframes <= 0) mashHitsTaken++;
      }
    }
  }
  assert.ok(mashHitsTaken >= 2, `mash_bot must take real damage (took ${mashHitsTaken})`);
  assert.ok(mashState.whiffs >= 3, 'mash_bot must trigger anti-mash recovery');

  // Bot B: Watches for GOLD_GLINT (0.12s before impact) and dodges crimson unparryables at 0.06s
  const parryState = createSlashState();
  const parryWave = makeWave();
  let parryHitsTaken = 0;
  let maxChain = 0;
  for (let step = 0; step <= 320; step++) {
    const now = step * 0.01;
    stepSlash(parryState, 0.01);
    for (const th of parryWave) {
      const ev = evaluateThreat(th, now);
      if (!th.parried && ev.parryable && ev.timeLeft <= 0.12) {
        const res = triggerSlash(parryState, parryWave, now);
        if (res.outcome === 'parry') maxChain = Math.max(maxChain, res.chain);
      } else if (!th.parried && th.parryable === false && ev.phase === THREAT_PHASE.CRIMSON && ev.timeLeft <= 0.06) {
        triggerSlash(parryState, parryWave, now); // Clean timed dodge!
      }
      if (!th.parried && !th.resolved && now >= th.impactAt) {
        th.resolved = true;
        if (parryState.iframes <= 0) parryHitsTaken++;
      }
    }
  }
  assert.equal(parryHitsTaken, 0, 'parry_bot must clear the entire sequence cleanly');
  assert.equal(parryState.parries, 3, 'parry_bot must parry all 3 gold-glint threats');
  assert.equal(maxChain, 3, 'parry_bot must reach 3-CHAIN STAR COUNTER with 0.00s cooldown refund');
  assert.equal(parryState.reflectedOrbs, 2, 'parry_bot must reflect both enemy projectiles');

  console.log(`PASS reactive_parry_fsm.mjs — mash_bot took ${mashHitsTaken} hits; parry_bot took 0 hits with 3-chain parry & 2 deflected orbs`);
}
