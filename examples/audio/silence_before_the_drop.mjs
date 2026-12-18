// silence_before_the_drop.mjs — Dynamic WebAudio choreography helper.
// Implements the "Silence Before the Drop" 200 ms lowpass sweep + gain duck,
// 3-layer frame-0 sub-bass boom (68 -> 23 Hz), polyphony cap, per-key rate limiting,
// and safe mobile haptic pulses.

export function createDynamicAudio({ maxVoices = 14 } = {}) {
  let ctx = null;
  let musicGain = null;
  let musicFilter = null;
  let muted = true;
  let calmFx = false;
  const ends = [];
  const lastAt = new Map();

  function unlock() {
    if (!ctx) {
      const AC = globalThis.AudioContext || globalThis.webkitAudioContext;
      if (!AC) return null;
      try { ctx = new AC(); } catch { return null; }
    }
    if (ctx.state === 'suspended') ctx.resume().catch(() => {});
    if (!musicFilter && ctx) {
      musicFilter = ctx.createBiquadFilter();
      musicFilter.type = 'lowpass';
      musicFilter.frequency.value = 18000;
      musicGain = ctx.createGain();
      musicGain.gain.value = 1.0;
      musicFilter.connect(musicGain);
      musicGain.connect(ctx.destination);
    }
    muted = false;
    return ctx;
  }

  function room(dur, must = false) {
    if (!ctx) return false;
    const now = ctx.currentTime;
    for (let i = ends.length - 1; i >= 0; i--) if (ends[i] <= now) ends.splice(i, 1);
    if (ends.length >= maxVoices && !must) return false;
    ends.push(now + dur);
    return true;
  }

  function canPlay(key, gap = 0.05) {
    if (muted || !ctx) return false;
    const now = ctx.currentTime;
    const prev = lastAt.get(key) ?? -1;
    if (now - prev < gap) return false;
    lastAt.set(key, now);
    return true;
  }

  // 3-layer impact drop: 0 ms click transient -> 15 ms 68 -> 23 Hz chest-thump sub-bass boom.
  function impactDrop(gainScale = 1.0, delay = 0.0) {
    if (muted || !ctx || !room(0.45, true)) return;
    const t0 = ctx.currentTime + delay;

    // Layer 1: crisp 18 ms tactile transient click
    const click = ctx.createOscillator();
    const clickG = ctx.createGain();
    click.type = 'triangle';
    click.frequency.setValueAtTime(1400, t0);
    click.frequency.exponentialRampToValueAtTime(190, t0 + 0.018);
    clickG.gain.setValueAtTime(0.16 * gainScale, t0);
    clickG.gain.exponentialRampToValueAtTime(0.001, t0 + 0.022);
    click.connect(clickG).connect(ctx.destination);
    click.start(t0);
    click.stop(t0 + 0.024);

    // Layer 2: 15 ms delayed sub-bass drop (68 Hz -> 23 Hz)
    const sub = ctx.createOscillator();
    const subG = ctx.createGain();
    const tSub = t0 + 0.015;
    sub.type = 'sine';
    sub.frequency.setValueAtTime(68, tSub);
    sub.frequency.exponentialRampToValueAtTime(23, tSub + 0.34);
    subG.gain.setValueAtTime(0.001, tSub);
    subG.gain.linearRampToValueAtTime(0.32 * gainScale, tSub + 0.018);
    subG.gain.exponentialRampToValueAtTime(0.001, tSub + 0.38);
    sub.connect(subG).connect(ctx.destination);
    sub.start(tSub);
    sub.stop(tSub + 0.4);
  }

  // "Silence Before the Drop": 200 ms music lowpass sweep to 520 Hz + gain duck -> sub-bass boom.
  function silenceBeforeTheDrop(dur = 0.22) {
    if (muted || !ctx) return;
    const now = ctx.currentTime;
    const hold = Math.max(0.18, Math.min(0.32, dur));

    if (musicFilter && musicGain) {
      musicFilter.frequency.cancelScheduledValues(now);
      musicFilter.frequency.setValueAtTime(Math.max(400, musicFilter.frequency.value || 18000), now);
      musicFilter.frequency.linearRampToValueAtTime(520, now + 0.02);
      musicFilter.frequency.linearRampToValueAtTime(18000, now + hold);

      musicGain.gain.cancelScheduledValues(now);
      musicGain.gain.setValueAtTime(musicGain.gain.value || 1.0, now);
      musicGain.gain.linearRampToValueAtTime(0.18, now + 0.02);
      musicGain.gain.linearRampToValueAtTime(1.0, now + hold);
    }

    impactDrop(1.08, hold * 0.85);
    vibrate([22, 24, 52]);
  }

  function vibrate(pattern) {
    if (calmFx || typeof navigator === 'undefined' || !navigator.vibrate) return;
    try { navigator.vibrate(pattern); } catch {}
  }

  return {
    unlock,
    canPlay,
    room,
    impactDrop,
    silenceBeforeTheDrop,
    setMuted: v => { muted = !!v; },
    setCalmFx: v => { calmFx = !!v; },
    get musicInput() { return musicFilter; },
  };
}
