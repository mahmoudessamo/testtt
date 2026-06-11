// ════════════════════════════════════════════════════════════════════════
// ENTITIES — Particle, Pin, Funnel, Hero, Drain (all procedural Phaser art)
// ════════════════════════════════════════════════════════════════════════

class Particle {
  // Physics body using Phaser arcade. type drives color & danger.
  constructor(scene, x, y, type) {
    this.scene = scene;
    this.type = type;
    this.dead = false;
    this.landed = false;

    const colorMap = {
      water: [C.water, C.waterLight, C.waterDeep],
      lava: [C.lava, C.lavaLight, C.lavaDeep],
      poison: [C.poison, C.poisonLight, C.poisonDeep],
    };
    const [base, light, deep] = colorMap[type];
    this.base = base;
    this.light = light;
    this.deep = deep;

    // Soft outer glow for ALL types (gives liquid a luminous feel)
    this.glow = scene.add.circle(x, y, PARTICLE_R * 2.1, base, type === 'water' ? 0.18 : 0.28);

    // Deep shadow rim under the droplet
    this.rim = scene.add.circle(x, y + 1.5, PARTICLE_R + 1.5, deep, 0.55);

    // Core circle as arcade sprite via graphics-textured circle
    this.gfx = scene.add.circle(x, y, PARTICLE_R, base);
    scene.physics.add.existing(this.gfx);
    const body = this.gfx.body;
    body.setCircle(PARTICLE_R);
    body.setBounce(0.28);
    body.setCollideWorldBounds(false);
    body.setDragX(18);

    // Bright specular highlight (top-left)
    this.hi = scene.add.circle(x - 3, y - 3.5, PARTICLE_R * 0.4, 0xffffff, 0.9);
    // Secondary soft sheen
    this.sheen = scene.add.circle(x + 2.5, y + 2.5, PARTICLE_R * 0.28, light, 0.55);

    this.t = Math.random() * 6.28;
    this.prevY = y;
  }

  update(dt) {
    if (this.dead) return;
    const g = this.gfx;
    const sx = g.scaleX, sy = g.scaleY;
    this.glow.setPosition(g.x, g.y);
    this.rim.setPosition(g.x, g.y + 1.5);
    this.hi.setPosition(g.x - 3 * sx, g.y - 3.5 * sy);
    this.sheen.setPosition(g.x + 2.5 * sx, g.y + 2.5 * sy);
    this.t += dt * 6;

    // Velocity-based stretch (liquid squashes when moving fast)
    const vy = g.body ? g.body.velocity.y : 0;
    const speed = Math.min(Math.abs(vy) / 600, 0.35);

    // Bubble/flicker animation per type
    if (this.type === 'poison') {
      const s = 1 + Math.sin(this.t) * 0.14;
      g.setScale(s + speed, (1 / s) - speed * 0.5);
      this.glow.setScale(1 + Math.sin(this.t * 1.3) * 0.15);
      this.glow.setAlpha(0.22 + Math.abs(Math.sin(this.t)) * 0.15);
    } else if (this.type === 'lava') {
      const flick = 0.24 + Math.abs(Math.sin(this.t * 1.7)) * 0.28;
      this.glow.setAlpha(flick);
      this.glow.setScale(1.05 + Math.sin(this.t * 2.1) * 0.12);
      g.setScale(1 + speed * 0.6, 1 - speed * 0.4);
    } else {
      // water: gentle teardrop stretch when falling
      g.setScale(1 - speed * 0.4, 1 + speed * 0.7);
      this.glow.setAlpha(0.14 + Math.abs(Math.sin(this.t * 0.8)) * 0.08);
    }
    this.prevY = g.y;
  }

  destroy() {
    this.dead = true;
    this.gfx.destroy();
    this.hi.destroy();
    this.sheen.destroy();
    this.rim.destroy();
    if (this.glow) this.glow.destroy();
  }
}

class Pin {
  // A metallic pin that blocks particles until pulled.
  // orient 'h' = horizontal bar; 'v' = vertical bar.
  constructor(scene, x, y, orient, idx) {
    this.scene = scene;
    this.x = x;
    this.y = y;
    this.orient = orient;
    this.idx = idx;
    this.pulled = false;
    this.animating = false;

    const len = PIN_W;
    const th = PIN_THICK;
    this.w = orient === 'h' ? len : th;
    this.h = orient === 'h' ? th : len;

    this.container = scene.add.container(x, y);

    // Soft drop shadow (offset, blurred feel via low alpha layers)
    const shadow = scene.add.rectangle(3, 4, this.w + 6, this.h + 6, 0x000000, 0.28);
    shadow.setOrigin(0.5);
    const shadow2 = scene.add.rectangle(2, 3, this.w + 2, this.h + 2, 0x000000, 0.22);
    shadow2.setOrigin(0.5);

    // Silver body with metallic gradient (dark base + light top half)
    this.body = scene.add.rectangle(0, 0, this.w, this.h, C.pinBodyShade);
    this.body.setStrokeStyle(2.5, 0x6a7088);
    // Lighter upper metallic band
    const metalTop = orient === 'h'
      ? scene.add.rectangle(0, -this.h * 0.25, this.w - 4, this.h * 0.46, C.pinBody)
      : scene.add.rectangle(-this.w * 0.25, 0, this.w * 0.46, this.h - 4, C.pinBody);
    // Bright highlight strip
    const hiStrip = orient === 'h'
      ? scene.add.rectangle(0, -this.h * 0.3, this.w * 0.92, this.h * 0.14, 0xffffff, 0.55)
      : scene.add.rectangle(-this.w * 0.3, 0, this.w * 0.14, this.h * 0.92, 0xffffff, 0.55);
    // End caps (darker)
    const cap1 = orient === 'h'
      ? scene.add.rectangle(-this.w / 2 + 2, 0, 4, this.h, 0x6a7088)
      : scene.add.rectangle(0, -this.h / 2 + 2, this.w, 4, 0x6a7088);

    // Gold handle (rounded knob at one end) with depth
    const hx = orient === 'h' ? this.w / 2 + 9 : 0;
    const hy = orient === 'h' ? 0 : this.h / 2 + 9;
    const handleShadow = scene.add.circle(hx + 1, hy + 2, 12, 0x000000, 0.3);
    const handleDeep = scene.add.circle(hx, hy, 12, C.pinHandleShade);
    this.handle = scene.add.circle(hx, hy, 10.5, C.pinHandle);
    this.handle.setStrokeStyle(2, 0xc78a0e);
    const handleHi = scene.add.circle(hx - 3.5, hy - 3.5, 4, 0xfff4c0, 0.9);
    // Subtle gold glow ring (pull affordance)
    this.handleGlow = scene.add.circle(hx, hy, 16, C.pinHandle, 0.18);

    this.container.add([shadow, shadow2, this.body, metalTop, hiStrip, cap1,
      this.handleGlow, handleShadow, handleDeep, this.handle, handleHi]);
    this.handleEnd = { x: hx, y: hy };

    // Pulsing glow to invite tapping
    scene.tweens.add({
      targets: this.handleGlow, alpha: 0.35, scale: 1.25,
      yoyo: true, repeat: -1, duration: 900, ease: 'Sine.easeInOut',
    });

    // Generous hit area covering body + handle. A SINGLE press (pointerdown)
    // pulls the pin immediately — no need to release.
    const hitR = Math.max(this.w, this.h) / 2 + 14;
    this.container.setSize(hitR * 2, hitR * 2);
    this.container.setInteractive(
      new Phaser.Geom.Circle(0, 0, hitR),
      Phaser.Geom.Circle.Contains
    );
    this.container.on('pointerdown', () => {
      // Instant tactile press feedback, then pull on the same press.
      this.scene.tweens.add({ targets: this.handle, scale: 0.85, duration: 50, yoyo: true });
      scene.tryPullPin(this);
    });

    // Static physics blocker rectangle aligned to body
    this.blocker = scene.add.rectangle(x, y, this.w, this.h, 0x000000, 0);
    scene.physics.add.existing(this.blocker, true);
  }

  pull() {
    if (this.pulled || this.animating) return false;
    this.animating = true;
    this.pulled = true;
    SFX.pinpull();
    if (navigator.vibrate) navigator.vibrate(15);

    // Slide out toward the handle direction
    const dx = this.orient === 'h' ? (this.handleEnd.x > 0 ? 220 : -220) : 0;
    const dy = this.orient === 'v' ? (this.handleEnd.y > 0 ? 220 : -220) : 0;
    // pin handle always points outward/right for h, down for v in our setup
    const slideX = this.orient === 'h' ? 240 : 0;
    const slideY = this.orient === 'v' ? 240 : 0;

    // disable blocker immediately so particles can flow
    if (this.blocker.body) this.blocker.body.enable = false;
    this.blocker.setActive(false);

    // One fluid slide-out: gently accelerate as it's pulled free.
    // A short scale "pop" on the handle adds tactile feedback without a stutter.
    this.scene.tweens.add({
      targets: this.container,
      x: this.x + (this.orient === 'h' ? slideX : 0),
      y: this.y + (this.orient === 'v' ? slideY : 0),
      alpha: 0,
      duration: 420,
      ease: 'Cubic.easeIn',
      onComplete: () => { this.animating = false; this.container.setVisible(false); },
    });
    // Subtle handle pop at the moment of the pull (no rotation wobble)
    this.scene.tweens.add({
      targets: this.handle, scale: 1.4, duration: 110,
      yoyo: true, ease: 'Sine.easeOut',
    });
    // Spark puff at the socket
    if (this.scene.pinPuff) this.scene.pinPuff(this.x, this.y);
    return true;
  }
}

class Funnel {
  // A slanted deflector that redirects particles left/right.
  // If `pinHandle` is true, it shows a clickable gold pin and SLIDES AWAY
  // when tapped, letting trapped particles roll/fall free.
  constructor(scene, x, y, dir, len, opts) {
    this.scene = scene;
    this.x = x; this.y = y;
    this.dir = dir; this.len = len;
    this.removed = false;
    this.animating = false;
    opts = opts || {};
    this.hasPin = !!opts.pin;

    const angle = dir === 'right' ? 0.5 : -0.5; // radians slope
    this.angle = angle;

    this.container = scene.add.container(x, y);
    this.container.setRotation(angle);

    // shadow + metallic bar drawn in LOCAL space (container handles rotation)
    const shadow = scene.add.rectangle(2, 4, len + 4, 14, 0x000000, 0.3);
    this.bar = scene.add.rectangle(0, 0, len, 12, C.pipeShade);
    this.bar.setStrokeStyle(2, C.pipeDark);
    const hi = scene.add.rectangle(0, -3, len - 6, 3, 0xffffff, 0.4);
    this.container.add([shadow, this.bar, hi]);

    // physics blocker rectangle (rotated)
    this.rect = scene.add.rectangle(x, y, len, 12, 0x000000, 0);
    this.rect.setRotation(angle);
    scene.physics.add.existing(this.rect, true);
    if (this.rect.body) {
      // arcade bodies are axis-aligned; approximate the rotated bar's bounds
      const aw = Math.abs(Math.cos(angle)) * len + Math.abs(Math.sin(angle)) * 12;
      const ah = Math.abs(Math.sin(angle)) * len + Math.abs(Math.cos(angle)) * 12;
      this.rect.body.setSize(aw, ah);
      this.rect.body.updateFromGameObject();
    }

    if (this.hasPin) {
      // gold pin handle at the UPPER end of the bar (so it's reachable)
      const hx = dir === 'right' ? -len / 2 : len / 2;
      const handleGlow = scene.add.circle(hx, 0, 16, C.pinHandle, 0.2);
      const handleShadow = scene.add.circle(hx + 1, 2, 12, 0x000000, 0.3);
      const handleDeep = scene.add.circle(hx, 0, 12, C.pinHandleShade);
      const handle = scene.add.circle(hx, 0, 10.5, C.pinHandle);
      handle.setStrokeStyle(2, 0xc78a0e);
      const handleHi = scene.add.circle(hx - 3.5, -3.5, 4, 0xfff4c0, 0.9);
      this.container.add([handleGlow, handleShadow, handleDeep, handle, handleHi]);

      scene.tweens.add({
        targets: handleGlow, alpha: 0.4, scale: 1.3,
        yoyo: true, repeat: -1, duration: 900, ease: 'Sine.easeInOut',
      });

      // generous hit area on the whole bar
      this.container.setSize(len + 30, 40);
      this.container.setInteractive(
        new Phaser.Geom.Rectangle(-(len + 30) / 2, -20, len + 30, 40),
        Phaser.Geom.Rectangle.Contains
      );
      this.container.on('pointerdown', () => scene.tryPullFunnel(this));
    }
  }

  pull() {
    if (this.removed || this.animating) return false;
    this.animating = true;
    this.removed = true;
    SFX.pinpull();
    if (navigator.vibrate) navigator.vibrate(15);

    // disable blocker immediately so particles flow
    if (this.rect.body) this.rect.body.enable = false;
    this.rect.setActive(false);

    // bar tips over and falls away
    const fallDir = this.dir === 'right' ? 1.4 : -1.4;
    this.scene.tweens.add({
      targets: this.container,
      rotation: this.angle + fallDir,
      y: this.y + 160,
      alpha: 0,
      duration: 480,
      ease: 'Quad.easeIn',
      onComplete: () => { this.animating = false; this.container.setVisible(false); },
    });
    if (this.scene.pinPuff) this.scene.pinPuff(this.x, this.y);
    return true;
  }
}

class Drain {
  // Catches hazard particles harmlessly off to the side at the bottom.
  constructor(scene, x, y, w) {
    this.scene = scene;
    this.zone = scene.add.rectangle(x, y, w, 30, 0x1a2138, 0.6);
    this.zone.setStrokeStyle(2, C.pipeDark);
    scene.add.text(x, y, '⌄', { fontSize: '18px', color: HEX.muted }).setOrigin(0.5);
  }
}

class Hero {
  // Cute cartoon hero (boy/girl) with expressions.
  constructor(scene, x, y, kind) {
    this.scene = scene;
    this.kind = kind; // 'boy' | 'girl'
    this.container = scene.add.container(x, y);
    this.mood = 'idle';
    this.t = 0;

    const skin = 0xffd9b3;
    const hair = kind === 'girl' ? 0x6b3fa0 : 0x5a3a1e;
    const shirt = kind === 'girl' ? 0xff8fc4 : 0x4aa3ff;

    // body
    this.bodyShape = scene.add.ellipse(0, 14, 30, 26, shirt);
    // head
    this.head = scene.add.circle(0, -8, 18, skin);
    this.head.setStrokeStyle(2, 0xe0b48f);
    // hair
    if (kind === 'girl') {
      this.hair = scene.add.ellipse(0, -16, 40, 26, hair);
      this.hairL = scene.add.ellipse(-15, -2, 12, 24, hair);
      this.hairR = scene.add.ellipse(15, -2, 12, 24, hair);
    } else {
      this.hair = scene.add.ellipse(0, -18, 36, 18, hair);
    }
    // eyes
    this.eyeL = scene.add.circle(-7, -9, 3.2, 0x222244);
    this.eyeR = scene.add.circle(7, -9, 3.2, 0x222244);
    // mouth
    this.mouth = scene.add.arc(0, -2, 6, 0, 180, false, 0xc0392b);
    this.mouth.setStrokeStyle(2, 0xc0392b);

    const layers = kind === 'girl'
      ? [this.hairL, this.hairR, this.bodyShape, this.head, this.hair, this.eyeL, this.eyeR, this.mouth]
      : [this.bodyShape, this.head, this.hair, this.eyeL, this.eyeR, this.mouth];
    this.container.add(layers);
  }

  setMood(m) {
    this.mood = m;
    if (m === 'worried') {
      this.eyeL.setScale(1.3); this.eyeR.setScale(1.3);
      this.mouth.setScale(0.6, 1.4);
    } else if (m === 'happy') {
      this.mouth.setScale(1.6, 1);
      this.eyeL.setScale(1); this.eyeR.setScale(1);
    } else {
      this.eyeL.setScale(1); this.eyeR.setScale(1);
      this.mouth.setScale(1);
    }
  }

  update(dt) {
    this.t += dt;
    // gentle idle bob
    const bob = Math.sin(this.t * 2) * 2;
    this.head.y = -8 + bob;
    if (this.kind === 'girl' && this.hair) this.hair.y = -16 + bob;
    else if (this.hair) this.hair.y = -18 + bob;
    this.eyeL.y = -9 + bob; this.eyeR.y = -9 + bob;
    this.mouth.y = -2 + bob;
    if (this.mood === 'worried') {
      this.container.x += Math.sin(this.t * 30) * 0.5;
    }
  }

  celebrate() {
    this.setMood('happy');
    this.scene.tweens.add({
      targets: this.container, y: this.container.y - 20, yoyo: true,
      repeat: 3, duration: 220, ease: 'Quad.easeOut',
    });
  }
}
