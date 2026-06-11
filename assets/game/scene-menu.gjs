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

    // Hero / Info button
    this.makeButton(w / 2, h * 0.88, 220, 54, 'HEROES & INFO', C.panel, HEX.text, () => {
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
    g.fillGradientStyle(C.bgGrad, C.bgGrad, C.bg, C.bg, 1);
    g.fillRect(0, 0, w, h);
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

  update(time, delta) {
    const dt = delta / 1000;
    const h = this.scale.height;
    if (this.heroPrev) this.heroPrev.update(dt);
    this.previewParts.forEach(p => {
      p.y += p.vy * dt;
      if (p.y > h * 0.64) p.y = h * 0.3;
    });
  }
}

function applySoundSetting(on) {
  window.__soundOn = on;
}
