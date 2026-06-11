// ════════════════════════════════════════════════════════════════════════
// MENU SCENE — title, play, hero select, game info
// ════════════════════════════════════════════════════════════════════════

class MenuScene extends Phaser.Scene {
  constructor() { super('MenuScene'); }

  create() {
    this.save = loadSave();
    const w = this.scale.width, h = this.scale.height;
    this.W = w; this.H = h;

    this.drawBg();

    // Title
    const title = this.add.text(w / 2, h * 0.18, 'PIN PULL', {
      fontFamily: 'Arial Black, Arial', fontSize: Math.min(w * 0.13, 56) + 'px',
      fontStyle: 'bold', color: HEX.gold,
    }).setOrigin(0.5);
    title.setStroke('#7a5400', 8);
    const title2 = this.add.text(w / 2, h * 0.18 + Math.min(w * 0.13, 56) * 0.85, 'PANIC', {
      fontFamily: 'Arial Black, Arial', fontSize: Math.min(w * 0.13, 56) + 'px',
      fontStyle: 'bold', color: HEX.red,
    }).setOrigin(0.5);
    title2.setStroke('#5a1020', 8);
    this.tweens.add({ targets: [title, title2], scale: 1.04, yoyo: true, repeat: -1, duration: 1400, ease: 'Sine.easeInOut' });

    // Animated preview particles behind
    this.previewParts = [];
    for (let i = 0; i < 12; i++) {
      const types = ['water', 'lava', 'poison'];
      const ty = types[i % 3];
      const cmap = { water: C.water, lava: C.lava, poison: C.poison };
      const p = this.add.circle(Phaser.Math.Between(40, w - 40), Phaser.Math.Between(h * 0.3, h * 0.62), 7, cmap[ty], 0.55);
      p.vy = Phaser.Math.Between(20, 50);
      this.previewParts.push(p);
    }

    // Mini hero preview
    this.heroPrev = new Hero(this, w / 2, h * 0.48, this.save.hero || 'boy');
    this.heroPrev.container.setScale(1.4);

    // Instruction
    this.add.text(w / 2, h * 0.6, 'Pull the pins in the right order\nand rescue the hero!', {
      fontFamily: 'Arial', fontSize: '15px', color: HEX.muted, align: 'center',
    }).setOrigin(0.5);

    // Stats: highest level + stars
    let totalStars = 0;
    Object.values(this.save.stars || {}).forEach(s => totalStars += s);
    this.add.text(w / 2, h * 0.67, `★ ${totalStars}    Level ${this.save.unlocked}    🪙 ${this.save.coins || 0}`, {
      fontFamily: 'Arial', fontSize: '16px', color: HEX.gold,
    }).setOrigin(0.5);

    // PLAY button
    this.makeButton(w / 2, h * 0.78, 220, 64, 'PLAY', C.green, '#0d3018', () => {
      SFX.click();
      this.scene.start('GameScene', { level: this.save.unlocked });
    });

    // How to Play button
    this.makeButton(w / 2, h * 0.875, 220, 50, 'HOW TO PLAY', C.panel, HEX.gold, () => {
      SFX.click();
      this.showHowToPlay();
    }, C.gold);

    // Hero / Info button
    this.makeButton(w / 2, h * 0.95, 220, 50, 'HEROES & INFO', C.panel, HEX.text, () => {
      SFX.click();
      this.showInfo();
    }, C.blue);

    // Sound toggle (top-right)
    this.soundBtn = this.add.text(w - 24, 18, this.save.sound ? '🔊' : '🔇', {
      fontFamily: 'Arial', fontSize: '26px',
    }).setOrigin(1, 0).setInteractive({ useHandCursor: true });
    this.soundBtn.on('pointerdown', () => {
      this.save.sound = !this.save.sound;
      writeSave(this.save);
      this.soundBtn.setText(this.save.sound ? '🔊' : '🔇');
      applySoundSetting(this.save.sound);
      if (this.save.sound) SFX.click();
    });
    applySoundSetting(this.save.sound);
  }

  drawBg() {
    const w = this.scale.width, h = this.scale.height;
    const g = this.add.graphics();
    g.fillGradientStyle(C.bgTop, C.bgTop, C.bg, C.bg, 1);
    g.fillRect(0, 0, w, h);

    // Twinkling background stars
    this.stars = [];
    for (let i = 0; i < 30; i++) {
      const s = this.add.circle(
        Phaser.Math.Between(0, w), Phaser.Math.Between(0, h * 0.95),
        Phaser.Math.FloatBetween(0.8, 2.2), C.star, Phaser.Math.FloatBetween(0.2, 0.7)
      );
      s.twT = Math.random() * 6.28;
      s.twS = Phaser.Math.FloatBetween(1.5, 3.5);
      this.stars.push(s);
    }

    // Soft radial glow behind title
    const glow = this.add.circle(w / 2, h * 0.2, w * 0.42, C.panelGlow, 0.15);

    // decorative pipe edges
    g.fillStyle(0x182144, 0.6);
    g.fillRect(0, 0, 10, h); g.fillRect(w - 10, 0, 10, h);
  }

  makeButton(x, y, bw, bh, label, color, txtColor, cb, stroke) {
    const c = this.add.container(x, y);
    const shadow = this.add.rectangle(0, 4, bw, bh, 0x000000, 0.35).setOrigin(0.5);
    const bg = this.add.rectangle(0, 0, bw, bh, color);
    bg.setStrokeStyle(3, stroke || 0xffffff, 0.4);
    const t = this.add.text(0, 0, label, {
      fontFamily: 'Arial Black, Arial', fontSize: '22px', fontStyle: 'bold', color: txtColor,
    }).setOrigin(0.5);
    c.add([shadow, bg, t]);
    c.setSize(bw, bh);
    c.setInteractive(new Phaser.Geom.Rectangle(-bw / 2, -bh / 2, bw, bh), Phaser.Geom.Rectangle.Contains);
    c.on('pointerdown', () => { c.setScale(0.93); if (navigator.vibrate) navigator.vibrate(10); });
    c.on('pointerup', () => { this.tweens.add({ targets: c, scale: 1, duration: 80 }); cb(); });
    c.on('pointerout', () => c.setScale(1));
    return c;
  }

  showHowToPlay() {
    const w = this.scale.width, h = this.scale.height;
    const overlay = this.add.container(0, 0);
    const dim = this.add.rectangle(w / 2, h / 2, w, h, 0x000000, 0.78).setInteractive();
    const panel = this.add.rectangle(w / 2, h / 2, w * 0.92, h * 0.86, C.panel);
    panel.setStrokeStyle(3, C.gold);
    overlay.add([dim, panel]);

    const px = w * 0.5, top = h * 0.11;
    const titleT = this.add.text(px, top, 'HOW TO PLAY', {
      fontFamily: 'Arial Black, Arial', fontSize: '26px', color: HEX.gold,
    }).setOrigin(0.5);
    titleT.setStroke('#7a5400', 6);
    overlay.add(titleT);

    // ── Animated demo: a pin holding back water above a hero ──
    const demoY = top + 70;
    const demoBoard = this.add.rectangle(px, demoY, w * 0.6, 90, C.boardEdge, 0.5);
    demoBoard.setStrokeStyle(2, C.boardLight);
    overlay.add(demoBoard);

    // water droplets sitting on top of the demo pin
    const demoDrops = [];
    for (let i = 0; i < 3; i++) {
      const dr = this.add.circle(px - 16 + i * 16, demoY - 22, 7, C.water);
      const hi = this.add.circle(px - 16 + i * 16 - 2, demoY - 24, 3, C.waterLight, 0.8);
      overlay.add([dr, hi]);
      demoDrops.push({ dr, hi, ox: px - 16 + i * 16 });
    }

    // demo pin (horizontal) with gold handle
    const demoPin = this.add.rectangle(px, demoY - 6, 70, 14, C.pinBody);
    demoPin.setStrokeStyle(2, C.pinBodyShade);
    const demoHandle = this.add.circle(px + 44, demoY - 6, 10, C.pinHandle);
    demoHandle.setStrokeStyle(2, C.pinHandleShade);
    const demoHandleHi = this.add.circle(px + 41, demoY - 9, 3, 0xfff4c0, 0.9);
    overlay.add([demoPin, demoHandle, demoHandleHi]);

    // pointing finger / tap indicator
    const tapDot = this.add.circle(px + 44, demoY - 6, 16, 0xffffff, 0);
    tapDot.setStrokeStyle(3, 0xffffff, 0.9);
    overlay.add(tapDot);

    // mini hero below
    const demoHero = new Hero(this, px, demoY + 34, this.save.hero || 'boy');
    demoHero.container.setScale(0.8);
    overlay.add(demoHero.container);

    // Loop the demo: tap pulse -> pin slides -> water falls to hero -> reset
    this.htpDemo = { demoPin, demoHandle, demoHandleHi, demoDrops, tapDot, px, demoY, t: 0, phase: 0, demoHero };

    // ── Step instructions ──
    const steps = [
      ['1', 'TAP a gold pin handle to pull it out.', C.gold],
      ['2', 'Guide the blue WATER down to your hero.', C.water],
      ['3', 'Avoid LAVA & POISON — they harm the hero!', C.red],
      ['4', 'Pull pins in the RIGHT ORDER to win.', C.green],
    ];
    let yy = demoY + 78;
    steps.forEach(([num, txt, col]) => {
      const badge = this.add.circle(w * 0.13, yy, 13, col);
      const bt = this.add.text(w * 0.13, yy, num, {
        fontFamily: 'Arial Black, Arial', fontSize: '15px', color: '#0a1028',
      }).setOrigin(0.5);
      const t = this.add.text(w * 0.21, yy, txt, {
        fontFamily: 'Arial', fontSize: '14px', color: HEX.text,
        wordWrap: { width: w * 0.66 },
      }).setOrigin(0, 0.5);
      overlay.add([badge, bt, t]);
      yy += 46;
    });

    // Star tip
    const tip = this.add.text(px, yy + 6, '★ Use fewer pulls to earn 3 stars! ★', {
      fontFamily: 'Arial Black, Arial', fontSize: '14px', color: HEX.gold,
    }).setOrigin(0.5);
    overlay.add(tip);

    // GOT IT button
    const gotBtn = this.add.container(px, h * 0.9);
    const gbBg = this.add.rectangle(0, 0, 180, 52, C.green);
    gbBg.setStrokeStyle(3, 0xffffff, 0.4);
    const gbT = this.add.text(0, 0, 'GOT IT!', {
      fontFamily: 'Arial Black, Arial', fontSize: '20px', color: '#0d3018',
    }).setOrigin(0.5);
    gotBtn.add([gbBg, gbT]);
    gotBtn.setSize(180, 52);
    gotBtn.setInteractive(new Phaser.Geom.Rectangle(-90, -26, 180, 52), Phaser.Geom.Rectangle.Contains);
    gotBtn.on('pointerdown', () => { gotBtn.setScale(0.93); if (navigator.vibrate) navigator.vibrate(10); });
    gotBtn.on('pointerup', () => {
      this.tweens.add({ targets: gotBtn, scale: 1, duration: 80 });
      SFX.click();
      this.htpDemo = null;
      if (demoHero) demoHero.container.destroy();
      overlay.destroy();
    });
    gotBtn.on('pointerout', () => gotBtn.setScale(1));
    overlay.add(gotBtn);

    // Close X (top-right of panel)
    const closeBtn = this.add.text(px + w * 0.42, top - 6, '✕', {
      fontFamily: 'Arial Black, Arial', fontSize: '26px', color: HEX.red,
    }).setOrigin(0.5).setInteractive({ useHandCursor: true });
    closeBtn.on('pointerdown', () => {
      SFX.click();
      this.htpDemo = null;
      if (demoHero) demoHero.container.destroy();
      overlay.destroy();
    });
    overlay.add(closeBtn);
  }

  showInfo() {
    const w = this.scale.width, h = this.scale.height;
    const overlay = this.add.container(0, 0);
    const dim = this.add.rectangle(w / 2, h / 2, w, h, 0x000000, 0.7).setInteractive();
    const panel = this.add.rectangle(w / 2, h / 2, w * 0.9, h * 0.82, C.panel);
    panel.setStrokeStyle(3, C.blue);
    overlay.add([dim, panel]);

    const px = w * 0.5, top = h * 0.13;
    const titleT = this.add.text(px, top, 'GAME INFO', {
      fontFamily: 'Arial Black, Arial', fontSize: '24px', color: HEX.gold,
    }).setOrigin(0.5);
    overlay.add(titleT);

    // Particle descriptions
    const items = [
      ['water', C.water, 'Water — Safe liquid.', 'Guide it to the Hero to win!'],
      ['lava', C.lava, 'Lava — Molten rock.', 'Deadly to the Hero on contact!'],
      ['poison', C.poison, 'Poison — Toxic slime.', 'Keep it away at all costs!'],
    ];
    let yy = top + 36;
    items.forEach(([k, col, l1, l2]) => {
      const dot = this.add.circle(w * 0.16, yy, 12, col);
      const t1 = this.add.text(w * 0.22, yy - 9, l1, { fontFamily: 'Arial', fontSize: '15px', fontStyle: 'bold', color: HEX.text });
      const t2 = this.add.text(w * 0.22, yy + 6, l2, { fontFamily: 'Arial', fontSize: '12px', color: HEX.muted });
      overlay.add([dot, t1, t2]);
      yy += 46;
    });

    // Hero selection
    const heroLabel = this.add.text(px, yy + 4, 'CHOOSE YOUR HERO', {
      fontFamily: 'Arial Black, Arial', fontSize: '16px', color: HEX.text,
    }).setOrigin(0.5);
    overlay.add(heroLabel);

    const cardY = yy + 70;
    const sel = { val: this.save.hero || 'boy' };
    const boyCard = this.makeHeroCard(w * 0.32, cardY, 'boy', sel, overlay);
    const girlCard = this.makeHeroCard(w * 0.68, cardY, 'girl', sel, overlay);
    this.heroCards = { boy: boyCard, girl: girlCard };
    this.refreshHeroCards(sel.val);

    // Close button (top-right of panel)
    const closeBtn = this.add.text(w * 0.5 + w * 0.42, top - 10, '✕', {
      fontFamily: 'Arial Black, Arial', fontSize: '26px', color: HEX.red,
    }).setOrigin(0.5).setInteractive({ useHandCursor: true });
    closeBtn.on('pointerdown', () => {
      SFX.click();
      this.save.hero = sel.val;
      writeSave(this.save);
      if (this.heroPrev) {
        this.heroPrev.container.destroy();
        this.heroPrev = new Hero(this, w / 2, h * 0.48, sel.val);
        this.heroPrev.container.setScale(1.4);
      }
      overlay.destroy();
    });
    overlay.add(closeBtn);
  }

  makeHeroCard(x, y, kind, sel, overlay) {
    const c = this.add.container(x, y);
    const card = this.add.rectangle(0, 0, 110, 130, C.panelLight);
    card.setStrokeStyle(3, 0x3a4a78);
    const hero = new Hero(this, 0, -6, kind);
    hero.container.setScale(1.2);
    const label = this.add.text(0, 50, kind === 'boy' ? 'BOY' : 'GIRL', {
      fontFamily: 'Arial Black, Arial', fontSize: '16px', color: HEX.text,
    }).setOrigin(0.5);
    c.add([card, hero.container, label]);
    c.setSize(110, 130);
    c.setInteractive(new Phaser.Geom.Rectangle(-55, -65, 110, 130), Phaser.Geom.Rectangle.Contains);
    c.on('pointerdown', () => {
      SFX.select();
      sel.val = kind;
      this.refreshHeroCards(kind);
    });
    c.cardRect = card;
    overlay.add(c);
    return c;
  }

  refreshHeroCards(selected) {
    Object.entries(this.heroCards).forEach(([k, c]) => {
      if (k === selected) {
        c.cardRect.setStrokeStyle(4, C.gold);
        c.setScale(1.08);
      } else {
        c.cardRect.setStrokeStyle(3, 0x3a4a78);
        c.setScale(1);
      }
    });
  }

  updateHtpDemo(dt) {
    const D = this.htpDemo;
    if (!D) return;
    if (D.demoHero) D.demoHero.update(dt);
    // clamp dt so a stutter/tab-switch can't cause a giant jump
    D.t += Math.min(dt, 0.05);

    // Phase windows (seconds): tap | slide | fall | settle | pause
    const T_TAP = 1.0, T_SLIDE = 0.45, T_FALL = 1.25, T_SETTLE = 0.45, T_PAUSE = 0.45;
    const cycle = T_TAP + T_SLIDE + T_FALL + T_SETTLE + T_PAUSE;
    const tt = D.t % cycle;

    const startY = D.demoY - 22;
    const endY = D.demoY + 30;
    // smootherstep — zero velocity at both ends => no visible "snap"
    const smooth = (x) => { const c = Phaser.Math.Clamp(x, 0, 1); return c * c * c * (c * (c * 6 - 15) + 10); };

    if (tt < T_TAP) {
      // Phase 0: reset everything, pulse the tap indicator
      const pulse = (tt % 0.5) / 0.5;
      D.tapDot.setScale(0.6 + pulse * 0.8).setAlpha(0.9 - pulse * 0.9);
      D.demoPin.setX(D.px).setAlpha(1).setVisible(true);
      D.demoHandle.setX(D.px + 44).setAlpha(1).setVisible(true);
      D.demoHandleHi.setX(D.px + 41).setAlpha(1).setVisible(true);
      D.demoDrops.forEach((o) => {
        o.dr.setPosition(o.ox, startY).setAlpha(1);
        o.hi.setPosition(o.ox - 2, startY - 2).setAlpha(0.8);
      });
    } else if (tt < T_TAP + T_SLIDE) {
      // Phase 1: pin slides out (eased)
      const p = smooth((tt - T_TAP) / T_SLIDE);
      D.tapDot.setAlpha(0);
      const off = p * 80;
      D.demoPin.setX(D.px + off).setAlpha(1 - p);
      D.demoHandle.setX(D.px + 44 + off).setAlpha(1 - p);
      D.demoHandleHi.setX(D.px + 41 + off).setAlpha((1 - p) * 0.9);
      // hold drops in place during slide
      D.demoDrops.forEach((o) => { o.dr.setPosition(o.ox, startY).setAlpha(1); o.hi.setPosition(o.ox - 2, startY - 2).setAlpha(0.8); });
    } else if (tt < T_TAP + T_SLIDE + T_FALL) {
      // Phase 2: water falls smoothly with gravity-like accel + slight stagger
      const p = (tt - T_TAP - T_SLIDE) / T_FALL;
      D.demoPin.setVisible(false);
      D.demoHandle.setVisible(false);
      D.demoHandleHi.setVisible(false);
      D.demoDrops.forEach((o, i) => {
        const stagger = i * 0.12;
        // remap so each drop uses its full remaining window (no division blow-up)
        const local = smooth((p - stagger) / (1 - stagger * 0.5));
        // gravity feel: accelerate downward (quadratic on the eased value)
        const fall = local * local;
        const yy = startY + (endY - startY) * fall;
        const xx = o.ox + (D.px - o.ox) * local * 0.45;
        o.dr.setPosition(xx, yy);
        o.hi.setPosition(xx - 2, yy - 2);
        // fade only at the very end as it reaches the hero
        const a = local > 0.85 ? 1 - (local - 0.85) / 0.15 : 1;
        o.dr.setAlpha(a);
        o.hi.setAlpha(a * 0.8);
      });
    } else {
      // Phase 3 + 4: drops absorbed (hidden), pin stays hidden until reset
      D.demoDrops.forEach((o) => { o.dr.setAlpha(0); o.hi.setAlpha(0); });
      D.demoPin.setVisible(false);
      D.demoHandle.setVisible(false);
      D.demoHandleHi.setVisible(false);
      D.tapDot.setAlpha(0);
    }
  }

  update(time, delta) {
    const dt = delta / 1000;
    const h = this.scale.height;
    if (this.htpDemo) this.updateHtpDemo(dt);
    if (this.heroPrev) this.heroPrev.update(dt);
    this.previewParts.forEach(p => {
      p.y += p.vy * dt;
      if (p.y > h * 0.64) p.y = h * 0.3;
    });
    // Twinkle stars
    if (this.stars) {
      this.stars.forEach(s => {
        s.twT += dt * s.twS;
        s.setAlpha(0.2 + Math.abs(Math.sin(s.twT)) * 0.5);
      });
    }
  }
}

function applySoundSetting(on) {
  window.__soundOn = on;
}
