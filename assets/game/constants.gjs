// ════════════════════════════════════════════════════════════════════════
// PIN PULL PANIC — constants, colors, level data, tuning
// ════════════════════════════════════════════════════════════════════════

const C = {
  bg: 0x0a1028,
  bgGrad: 0x18305c,
  bgTop: 0x1e3d72,
  board: 0x2b3656,
  boardLight: 0x4a5a88,
  boardEdge: 0x1a2138,
  boardGlow: 0x3a5a9a,
  pipe: 0xe2e7f2,
  pipeShade: 0x9ba2b8,
  pipeDark: 0x5a6178,
  pinBody: 0xeef1f8,
  pinBodyShade: 0xb3bacc,
  pinHandle: 0xffd64f,
  pinHandleShade: 0xe09a1e,
  water: 0x35b6ff,
  waterLight: 0xb3e6ff,
  waterDeep: 0x1878d6,
  lava: 0xff5320,
  lavaLight: 0xffd44d,
  lavaDeep: 0xc62a0a,
  poison: 0x4eff7a,
  poisonLight: 0xc6ffb0,
  poisonDeep: 0x1ea84a,
  text: 0xf5f6ff,
  panel: 0x1c2a52,
  panelLight: 0x2a3c6e,
  panelGlow: 0x3a5a9a,
  gold: 0xffd64f,
  green: 0x4eff7a,
  red: 0xff5b6e,
  blue: 0x35b6ff,
  star: 0x9bb4ff,
};

const HEX = {
  bg: '#0a1028',
  text: '#f5f6ff',
  muted: '#9aa6d4',
  gold: '#ffd64f',
  green: '#4eff7a',
  red: '#ff5b6e',
  blue: '#35b6ff',
  water: '#35b6ff',
  lava: '#ff5320',
  poison: '#4eff7a',
  panel: '#1c2a52',
};

const PIN_W = 64;        // length of a pin
const PIN_THICK = 18;    // thickness
const PARTICLE_R = 9;    // particle radius
const GRAVITY = 900;

// SFX presets
SFX.pinpull = makeSfx([, , 380, 0.02, 0.08, 0.18, 1, 1.4, -3, , , , , 0.2, , 0.1, 0.05]);
SFX.splash = makeSfx([, , 540, 0.01, 0.09, 0.25, 2, 1.2, 8, , , , , 0.3, , 0.1, 0.04]);
SFX.bubble = makeSfx([, , 180, 0.01, 0.04, 0.08, , 1.5, , , , , , , , , 0.03]);
SFX.sizzle = makeSfx([, , 1200, 0.01, 0.06, 0.1, 4, 1, , , , , , 0.5, , 0.1, 0.02]);

// Storage helpers
const SAVE_KEY = 'pinpull_save_v1';
function loadSave() {
  try {
    const raw = localStorage.getItem(SAVE_KEY);
    if (raw) return JSON.parse(raw);
  } catch (e) {}
  return { unlocked: 1, stars: {}, coins: 0, hero: 'boy', sound: true };
}
function writeSave(s) {
  try { localStorage.setItem(SAVE_KEY, JSON.stringify(s)); } catch (e) {}
}

// ── LEVEL DESIGN ──────────────────────────────────────────────────────
// Each level: grid of channels. The board is conceptual; we define
// emitters (particle sources), pins (blockers), funnels, and the hero gate.
// Coordinates are NORMALIZED (0..1) within the play board, converted at
// runtime. Pins block channels; pulling reveals flow.
//
// emitter: { x, type:'water'|'lava'|'poison', count }
// pin: { x, y, orient:'h'|'v', blocks:[emitter indices it gates] }
// funnels: list of slanted deflectors {x,y,dir:'left'|'right',len}
// hero at bottom center; goal = water count needed; optional drains catch hazards.

function buildLevels() {
  const L = [];

  // Helper to make a simple level spec
  function lvl(spec) { L.push(spec); }

  // ─── EARLY (1-8): water only, learn the mechanic ───
  lvl({ goal: 2, minPulls: 1,
    emitters: [{ x: 0.5, type: 'water', count: 3 }],
    pins: [{ x: 0.5, y: 0.55, orient: 'h' }],
    funnels: [], drains: [] });

  // Level 2: water rests on a slanted bar; the bar itself IS the pin —
  // tap it to remove it so the drops fall straight to the hero.
  lvl({ goal: 2, minPulls: 1,
    emitters: [{ x: 0.5, type: 'water', count: 3 }],
    pins: [],
    funnels: [{ x: 0.5, y: 0.5, dir: 'right', len: 0.34, pin: true }], drains: [] });

  lvl({ goal: 3, minPulls: 2,
    emitters: [{ x: 0.3, type: 'water', count: 2 }, { x: 0.7, type: 'water', count: 2 }],
    pins: [{ x: 0.3, y: 0.5, orient: 'h' }, { x: 0.7, y: 0.5, orient: 'h' }],
    funnels: [], drains: [] });

  lvl({ goal: 3, minPulls: 2,
    emitters: [{ x: 0.5, type: 'water', count: 4 }],
    pins: [{ x: 0.5, y: 0.45, orient: 'h' }],
    funnels: [{ x: 0.5, y: 0.65, dir: 'right', len: 0.34, pin: true }], drains: [] });

  lvl({ goal: 3, minPulls: 2,
    emitters: [{ x: 0.3, type: 'water', count: 3 }],
    pins: [{ x: 0.3, y: 0.4, orient: 'h' }],
    funnels: [{ x: 0.45, y: 0.6, dir: 'right', len: 0.34, pin: true }], drains: [] });

  lvl({ goal: 3, minPulls: 2,
    emitters: [{ x: 0.5, type: 'water', count: 4 }],
    pins: [{ x: 0.5, y: 0.4, orient: 'h' }],
    funnels: [{ x: 0.5, y: 0.62, dir: 'left', len: 0.3, pin: true }], drains: [] });

  lvl({ goal: 4, minPulls: 2,
    emitters: [{ x: 0.3, type: 'water', count: 3 }, { x: 0.7, type: 'water', count: 3 }],
    pins: [{ x: 0.3, y: 0.45, orient: 'h' }, { x: 0.7, y: 0.45, orient: 'h' }],
    funnels: [], drains: [] });

  lvl({ goal: 4, minPulls: 3,
    emitters: [{ x: 0.5, type: 'water', count: 5 }],
    pins: [{ x: 0.3, y: 0.4, orient: 'h' }, { x: 0.5, y: 0.55, orient: 'h' }, { x: 0.7, y: 0.4, orient: 'h' }],
    funnels: [], drains: [] });

  // ─── INTERMEDIATE (9-18): introduce lava & poison, order matters ───
  lvl({ goal: 3, minPulls: 2,
    emitters: [{ x: 0.3, type: 'lava', count: 2 }, { x: 0.7, type: 'water', count: 3 }],
    pins: [{ x: 0.3, y: 0.5, orient: 'h' }, { x: 0.7, y: 0.5, orient: 'h' }],
    funnels: [{ x: 0.3, y: 0.66, dir: 'left', len: 0.28 }, { x: 0.7, y: 0.66, dir: 'left', len: 0.2 }],
    drains: [{ x: 0.05 }] });

  lvl({ goal: 3, minPulls: 2,
    emitters: [{ x: 0.7, type: 'poison', count: 2 }, { x: 0.3, type: 'water', count: 3 }],
    pins: [{ x: 0.7, y: 0.5, orient: 'h' }, { x: 0.3, y: 0.5, orient: 'h' }],
    funnels: [{ x: 0.7, y: 0.66, dir: 'right', len: 0.28 }, { x: 0.3, y: 0.66, dir: 'right', len: 0.2 }],
    drains: [{ x: 0.95 }] });

  lvl({ goal: 3, minPulls: 3,
    emitters: [{ x: 0.5, type: 'lava', count: 2 }, { x: 0.2, type: 'water', count: 2 }, { x: 0.8, type: 'water', count: 2 }],
    pins: [{ x: 0.5, y: 0.4, orient: 'h' }, { x: 0.2, y: 0.55, orient: 'h' }, { x: 0.8, y: 0.55, orient: 'h' }],
    funnels: [{ x: 0.5, y: 0.55, dir: 'right', len: 0.35 }, { x: 0.25, y: 0.7, dir: 'right', len: 0.2 }, { x: 0.75, y: 0.7, dir: 'left', len: 0.2 }],
    drains: [{ x: 0.95 }] });

  lvl({ goal: 3, minPulls: 3,
    emitters: [{ x: 0.3, type: 'poison', count: 2 }, { x: 0.7, type: 'lava', count: 2 }, { x: 0.5, type: 'water', count: 3 }],
    pins: [{ x: 0.3, y: 0.4, orient: 'h' }, { x: 0.7, y: 0.4, orient: 'h' }, { x: 0.5, y: 0.6, orient: 'h' }],
    funnels: [{ x: 0.3, y: 0.55, dir: 'left', len: 0.25 }, { x: 0.7, y: 0.55, dir: 'right', len: 0.25 }],
    drains: [{ x: 0.05 }, { x: 0.95 }] });

  lvl({ goal: 4, minPulls: 3,
    emitters: [{ x: 0.4, type: 'lava', count: 2 }, { x: 0.6, type: 'water', count: 4 }],
    pins: [{ x: 0.4, y: 0.42, orient: 'h' }, { x: 0.6, y: 0.42, orient: 'h' }, { x: 0.5, y: 0.62, orient: 'v' }],
    funnels: [{ x: 0.4, y: 0.56, dir: 'left', len: 0.3 }],
    drains: [{ x: 0.05 }] });

  lvl({ goal: 3, minPulls: 3,
    emitters: [{ x: 0.25, type: 'water', count: 2 }, { x: 0.5, type: 'poison', count: 2 }, { x: 0.75, type: 'water', count: 2 }],
    pins: [{ x: 0.25, y: 0.45, orient: 'h' }, { x: 0.5, y: 0.45, orient: 'h' }, { x: 0.75, y: 0.45, orient: 'h' }],
    funnels: [{ x: 0.5, y: 0.6, dir: 'right', len: 0.35 }, { x: 0.25, y: 0.65, dir: 'right', len: 0.18 }, { x: 0.75, y: 0.65, dir: 'left', len: 0.18 }],
    drains: [{ x: 0.95 }] });

  lvl({ goal: 4, minPulls: 4,
    emitters: [{ x: 0.2, type: 'lava', count: 2 }, { x: 0.5, type: 'water', count: 4 }, { x: 0.8, type: 'poison', count: 2 }],
    pins: [{ x: 0.2, y: 0.4, orient: 'h' }, { x: 0.5, y: 0.45, orient: 'h' }, { x: 0.8, y: 0.4, orient: 'h' }, { x: 0.5, y: 0.65, orient: 'v' }],
    funnels: [{ x: 0.2, y: 0.55, dir: 'left', len: 0.18 }, { x: 0.8, y: 0.55, dir: 'right', len: 0.18 }],
    drains: [{ x: 0.05 }, { x: 0.95 }] });

  lvl({ goal: 4, minPulls: 3,
    emitters: [{ x: 0.35, type: 'water', count: 3 }, { x: 0.65, type: 'lava', count: 2 }],
    pins: [{ x: 0.65, y: 0.38, orient: 'h' }, { x: 0.35, y: 0.5, orient: 'h' }, { x: 0.5, y: 0.68, orient: 'v' }],
    funnels: [{ x: 0.65, y: 0.5, dir: 'right', len: 0.28 }],
    drains: [{ x: 0.95 }] });

  lvl({ goal: 3, minPulls: 3,
    emitters: [{ x: 0.5, type: 'poison', count: 3 }, { x: 0.5, type: 'water', count: 3 }],
    pins: [{ x: 0.5, y: 0.35, orient: 'h' }, { x: 0.5, y: 0.55, orient: 'h' }, { x: 0.35, y: 0.7, orient: 'v' }],
    funnels: [{ x: 0.5, y: 0.45, dir: 'left', len: 0.3 }],
    drains: [{ x: 0.05 }] });

  lvl({ goal: 4, minPulls: 4,
    emitters: [{ x: 0.25, type: 'lava', count: 2 }, { x: 0.5, type: 'water', count: 4 }, { x: 0.75, type: 'lava', count: 2 }],
    pins: [{ x: 0.25, y: 0.4, orient: 'h' }, { x: 0.75, y: 0.4, orient: 'h' }, { x: 0.5, y: 0.45, orient: 'h' }, { x: 0.5, y: 0.65, orient: 'h' }],
    funnels: [{ x: 0.25, y: 0.55, dir: 'left', len: 0.18 }, { x: 0.75, y: 0.55, dir: 'right', len: 0.18 }],
    drains: [{ x: 0.05 }, { x: 0.95 }] });

  // ─── ADVANCED (19-30): mixes, branches, tight ───
  for (let i = 19; i <= 30; i++) {
    const goal = 3 + (i % 3);
    const hazTypes = i % 2 === 0 ? 'lava' : 'poison';
    const altHaz = i % 2 === 0 ? 'poison' : 'lava';
    lvl({
      goal: goal, minPulls: 4 + Math.floor((i - 19) / 4),
      emitters: [
        { x: 0.2, type: hazTypes, count: 2 },
        { x: 0.5, type: 'water', count: goal + 2 },
        { x: 0.8, type: altHaz, count: 2 },
      ],
      pins: [
        { x: 0.2, y: 0.36, orient: 'h' },
        { x: 0.8, y: 0.36, orient: 'h' },
        { x: 0.5, y: 0.44, orient: 'h' },
        { x: 0.35, y: 0.6, orient: 'v' },
        { x: 0.65, y: 0.6, orient: 'v' },
        { x: 0.5, y: 0.72, orient: 'h' },
      ],
      funnels: [
        { x: 0.2, y: 0.5, dir: 'left', len: 0.16 },
        { x: 0.8, y: 0.5, dir: 'right', len: 0.16 },
        { x: 0.5, y: 0.58, dir: (i % 2 === 0 ? 'right' : 'left'), len: 0.22 },
      ],
      drains: [{ x: 0.05 }, { x: 0.95 }],
    });
  }

  return L;
}

const LEVELS = buildLevels();
