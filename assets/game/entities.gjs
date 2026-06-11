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
      water: [C.water, C.waterLight],
      lava: [C.lava, C.lavaLight],
      poison: [C.poison, C.poisonLight],
    };
    const [base, light] = colorMap[type];
    this.base = base;
    this.light = light;

    // Core circle as arcade sprite via graphics-textured circle
    this.gfx = scene.add.circle(x, y, PARTICLE_R, base);
    scene.physics.add.existing(this.gfx);
    const body = this.gfx.body;
    body.setCircle(PARTICLE_R);
    body.setBounce(0.25);
    body.setCollideWorldBounds(false);
    body.setDragX(20);

    // Highlight dot
    this.hi = scene.add.circle(x - 3, y - 3, PARTICLE_R * 0.35, light, 0.85);

    // Glow for hazards
    if (type !== 'water') {
      this.glow = scene.add.circle(x, y, PARTICLE_R * 1.8, base, 0.25);
    }
    this.t = Math.random() * 6.28;
  }

  update(dt) {
    if (this.dead) return;
    const g = this.gfx;
    this.hi.setPosition(g.x - 3, g.y - 3);
    if (this.glow) this.glow.setPosition(g.x, g.y);
    this.t += dt * 6;

    // Bubble/flicker animation
    if (this.type === 'poison') {
      const s = 1 + Math.sin(this.t) * 0.12;
      g.setScale(s, 1 / s);
    } else if (this.type === 'lava') {
      const flick = 0.2 + Math.abs(Math.sin(this.t * 1.7)) * 0.25;
      if (this.glow) this.glow.setAlpha(flick);
    }
  }

  destroy() {
    this.dead = true;
    this.gfx.destroy();
    this.hi.destroy();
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

    // Soft shadow
    const shadow = scene.add.rectangle(2, 3, this.w + 4, this.h + 4, 0x000000, 0.3);
    shadow.setOrigin(0.5);

    // Silver body
    this.body = scene.add.rectangle(0, 0, this.w, this.h, C.pinBody);
    this.body.setStrokeStyle(2, C.pinBodyShade);
    // Highlight strip
    const hiStrip = orient === 'h'
      ? scene.add.rectangle(0, -this.h * 0.22, this.w * 0.9, this.h * 0.2, 0xffffff, 0.4)
      : scene.add.rectangle(-this.w * 0.22, 0, this.w * 0.2, this.h * 0.9, 0xffffff, 0.4);

    // Gold handle (rounded knob at one end)
    const hx = orient === 'h' ? this.w / 2 + 9 : 0;
    const hy = orient === 'h' ? 0 : this.h / 2 + 9;
    this.handle = scene.add.circle(hx, hy, 11, C.pinHandle);
    this.handle.setStrokeStyle(2.5, C.pinHandleShade);
    const handleHi = scene.add.circle(hx - 3, hy - 3, 3.5, 0xffffff, 0.7);

    this.container.add([shadow, this.body, hiStrip, this.handle, handleHi]);
    this.handleEnd = { x: hx, y: hy };

    // Generous hit area covering body + handle
    const hitR = Math.max(this.w, this.h) / 2 + 14;
    this.container.setSize(hitR * 2, hitR * 2);
    this.container.setInteractive(
      new Phaser.Geom.Circle(0, 0, hitR),
      Phaser.Geom.Circle.Contains
    );
    this.container.on('pointerdown', () => scene.tryPullPin(this));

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

    this.scene.tweens.add({
      targets: this.container,
      x: this.x + (this.orient === 'h' ? slideX : 0),
      y: this.y + (this.orient === 'v' ? slideY : 0),
      alpha: 0,
      duration: 340,
      ease: 'Back.easeIn',
      onComplete: () => { this.animating = false; this.container.setVisible(false); },
    });
    return true;
  }
}

class Funnel {
  // A slanted deflector that redirects particles left/right.
  constructor(scene, x, y, dir, len) {
    this.scene = scene;
    const angle = dir === 'right' ? 0.5 : -0.5; // radians slope
    this.rect = scene.add.rectangle(x, y, len, 12, C.pipeShade);
    this.rect.setRotation(angle);
    this.rect.setStrokeStyle(2, C.pipeDark);
    // top highlight
    scene.physics.add.existing(this.rect, true);
    if (this.rect.body) {
      this.rect.body.setSize(len, 12);
    }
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
