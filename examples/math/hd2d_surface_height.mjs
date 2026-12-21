// hd2d_surface_height.mjs
// Standalone multi-height HD-2D world engine: walk-over AND walk-under overpasses,
// vaulted tunnel side-walls, one-way elevated cliff hops, and automated BFS clearance audit.
// Zero dependencies. Works in Node 22+ and any modern browser.
//
// Run self-test:
//   node examples/math/hd2d_surface_height.mjs

import assert from 'node:assert/strict';

const clamp = (v, lo, hi) => (v < lo ? lo : v > hi ? hi : v);

/**
 * Sample continuous surface elevation at world coordinate (x, y) given the actor's
 * previous ground height `prevH`. Hysteresis keeps actors cleanly under an overpass
 * when walking along the lower road, while smoothly climbing ramps onto the upper deck.
 */
export function surfaceHeightAt(world, x, y, prevH = 0) {
  const baseH = typeof world.baseHeight === 'function' ? world.baseHeight(x, y) : 0;
  let best = baseH;

  for (const d of world.decks || []) {
    // 1. Check connecting ramps first (continuous linear ascent from hLo to hHi)
    for (const r of d.ramps || []) {
      if (x >= r.x0 && x <= r.x1 && y >= r.y0 && y <= r.y1) {
        const span = r.axis === 'x' ? Math.max(1, r.x1 - r.x0) : Math.max(1, r.y1 - r.y0);
        let t = r.axis === 'x' ? (x - r.x0) / span : (y - r.y0) / span;
        if (r.lowEnd === 'max') t = 1 - t;
        const rh = r.hLo + (r.hHi - r.hLo) * clamp(t, 0, 1);
        if (Math.abs(rh - prevH) <= 0.72 || rh <= prevH + 0.55) {
          if (rh > best) best = rh;
        }
      }
    }

    // 2. Check main deck span with over/under hysteresis
    if (x >= d.x0 && x <= d.x1 && y >= d.y0 && y <= d.y1) {
      if (d.overUnder) {
        // Only lock onto the elevated bridge deck if already near deck elevation
        if (prevH >= d.baseH + (d.deckH - d.baseH) * 0.48) {
          best = Math.max(best, d.deckH);
        }
      } else {
        // Solid raised terrace / overlook: snap when within climb threshold
        if (prevH >= d.deckH - 0.58) {
          best = Math.max(best, d.deckH);
        }
      }
    }
  }

  return +best.toFixed(3);
}

/**
 * Returns true if a solid masonry/rock tunnel wall blocks (x, y) at elevation `h`.
 */
export function isBlockedBySolid(world, x, y, h, radius = 12) {
  for (const s of world.solids || []) {
    if (h > (s.topH ?? s.baseH + 1.4)) continue;
    if (x + radius > s.x0 && x - radius < s.x1 && y + radius > s.y0 && y - radius < s.y1) {
      return true;
    }
  }
  return false;
}

/**
 * Check one-way elevated cliff hop (actors can drop off the overlook edge to the lower road,
 * never climb backwards up the shear cliff face).
 */
export function tryOneWayHop(world, actor) {
  for (const hop of world.shortcuts || []) {
    const nearEdge = Math.hypot(actor.x - hop.fromX, actor.y - hop.fromY) <= (hop.r || 26);
    if (nearEdge && actor.h >= hop.fromH - 0.35) {
      actor.x = hop.toX;
      actor.y = hop.toY;
      actor.h = hop.toH;
      return hop.id;
    }
  }
  return null;
}

/**
 * Grid BFS clearance auditor (the same principle behind our `?whitebox=1` multi-seed validator):
 * proves a route exists from `start` to `goal` while respecting tunnel walls and elevation hysteresis.
 */
export function auditWalkableRoute(world, start, goal, { step = 20, maxClimb = 0.52 } = {}) {
  const key = (gx, gy, layer) => `${gx},${gy},${layer}`;
  const quant = v => Math.round(v / step);
  const sLayer = start.h > 0.65 ? 1 : 0;
  const gGx = quant(goal.x), gGy = quant(goal.y);

  const q = [{ gx: quant(start.x), gy: quant(start.y), h: start.h, layer: sLayer }];
  const seen = new Set([key(q[0].gx, q[0].gy, sLayer)]);
  const dirs = [[1, 0], [-1, 0], [0, 1], [0, -1]];

  while (q.length) {
    const cur = q.shift();
    if (Math.hypot((cur.gx - gGx) * step, (cur.gy - gGy) * step) <= step * 1.6) {
      return { ok: true, visited: seen.size, endH: cur.h };
    }
    for (const [dx, dy] of dirs) {
      const nx = cur.gx + dx, ny = cur.gy + dy;
      const wx = nx * step, wy = ny * step;
      if (wx < 0 || wx > world.w || wy < 0 || wy > world.h) continue;
      const nh = surfaceHeightAt(world, wx, wy, cur.h);
      // Allow stepping up only within maxClimb; dropping down is allowed at hop edges or ramps
      if (nh - cur.h > maxClimb) continue;
      if (isBlockedBySolid(world, wx, wy, nh, 8)) continue;
      const nLayer = nh > 0.65 ? 1 : 0;
      const k = key(nx, ny, nLayer);
      if (seen.has(k)) continue;
      seen.add(k);
      q.push({ gx: nx, gy: ny, h: nh, layer: nLayer });
    }
  }
  return { ok: false, visited: seen.size, endH: 0 };
}

// --- Self-test when executed directly ---
if (import.meta.url === `file://${process.argv[1]}`) {
  const sampleWorld = {
    w: 600,
    h: 600,
    baseHeight: () => 0,
    decks: [
      // Walk-over AND walk-under harbor overpass spanning x=[200..400], y=[260..340]
      {
        id: 'harbor_overpass',
        overUnder: true,
        x0: 200, x1: 400, y0: 260, y1: 340,
        baseH: 0, deckH: 1.35,
        ramps: [
          { axis: 'x', lowEnd: 'min', x0: 120, x1: 200, y0: 264, y1: 336, hLo: 0, hHi: 1.35 },
          { axis: 'x', lowEnd: 'max', x0: 400, x1: 480, y0: 264, y1: 336, hLo: 0, hHi: 1.35 },
        ],
      },
      // Elevated lighthouse overlook with south staircase + east one-way cliff hop
      {
        id: 'lighthouse_overlook',
        overUnder: false,
        x0: 40, x1: 160, y0: 60, y1: 160,
        baseH: 0, deckH: 1.15,
        ramps: [
          { axis: 'y', lowEnd: 'max', x0: 56, x1: 144, y0: 160, y1: 224, hLo: 0, hHi: 1.15 },
        ],
      },
    ],
    // Solid side rock walls flanking a sea-cave tunnel corridor at x=[76..124], y=[224..340]
    solids: [
      { id: 'cave_wall_l', x0: 48, x1: 76, y0: 228, y1: 336, baseH: 0, topH: 1.5 },
      { id: 'cave_wall_r', x0: 124, x1: 152, y0: 228, y1: 336, baseH: 0, topH: 1.5 },
    ],
    shortcuts: [
      { id: 'overlook_hop', fromX: 150, fromY: 110, toX: 210, toY: 110, fromH: 1.15, toH: 0, r: 24 },
    ],
  };

  // 1. Walking north along x=300 at ground height stays UNDER the overpass
  let hUnder = 0;
  for (let y = 420; y >= 180; y -= 20) hUnder = surfaceHeightAt(sampleWorld, 300, y, hUnder);
  assert.equal(hUnder, 0, 'North road walk must stay cleanly under the overpass');

  // 2. Walking east up the west ramp climbs smoothly onto deckH=1.35 and stays OVER the overpass
  let hOver = 0;
  for (let x = 100; x <= 300; x += 16) hOver = surfaceHeightAt(sampleWorld, x, 300, hOver);
  assert.equal(hOver, 1.35, 'West-to-east ramp walk must ascend onto overpass deck');

  // 3. Tunnel walls block sideways clipping while corridor stays open
  assert.equal(isBlockedBySolid(sampleWorld, 62, 280, 0), true, 'Left cave wall must block sideways clipping');
  assert.equal(isBlockedBySolid(sampleWorld, 100, 280, 0), false, 'Tunnel center corridor must stay walkable');

  // 4. One-way cliff hop drops cleanly from overlook to lower road, never climbs backwards
  const hero = { x: 148, y: 110, h: 1.15 };
  assert.equal(tryOneWayHop(sampleWorld, hero), 'overlook_hop');
  assert.equal(hero.h, 0);
  assert.equal(tryOneWayHop(sampleWorld, { x: 148, y: 110, h: 0 }), null, 'Cannot hop upward from lower road');

  // 5. Automated BFS proves both Under-Pass AND Overlook route are connected
  const rUnder = auditWalkableRoute(sampleWorld, { x: 300, y: 500, h: 0 }, { x: 300, y: 100 });
  const rOverlook = auditWalkableRoute(sampleWorld, { x: 100, y: 420, h: 0 }, { x: 100, y: 110 });
  assert.equal(rUnder.ok, true, 'Under-pass route must be walkable');
  assert.equal(rOverlook.ok, true, 'Sea-cave to elevated overlook route must be walkable');
  assert.equal(rOverlook.endH, 1.15, 'Overlook goal must end at elevated deck height');

  console.log('PASS hd2d_surface_height.mjs — over/under overpass, tunnel solids, one-way hop & BFS clearance verified');
}
