// ════════════════════════════════════════════════════════════════════════
// GAME OVER SCENE — level complete / failed
// ════════════════════════════════════════════════════════════════════════

class GameOverScene extends Phaser.Scene {
  constructor() { super('GameOverScene'); }

  init(data) { this.data2 = data || {}; }

  create() {
    const w = this.scale.width, h = this.scale.height;
    const d = this.data2;
    this.save = loadSave();

    // Dim bg with gradient
    const g = this.add.graphics();
    g.fillGradientStyle(C.bgTop, C.bgTop, C.bg, C.bg, 1);
    g.fillRect(0, 0, w, h);

    // Ambient twinkle stars
    this.stars = [];
    for (let i = 0; i < 24; i++) {
      const s = this.add.circle(
        Phaser.Math.Between(0, w), Phaser.Math.Between(0, h),
        Phaser.Math.FloatBetween(0.8, 2), C.star, Phaser.Math.FloatBetween(0.2, 0.6)
      );
      s.twT = Math.random() * 6.28;
      this.stars.push(s);
    }

    if (d.result === 'win') this.buildWin(d);
    else this.buildLose(d);
  }

  buildWin(d) {
    const w = this.scale.width, h = this.scale.height;

    const panel = this.add.rectangle(w / 2, h / 2, w * 0.86, h * 0.66, C.panel);
    panel.setStrokeStyle(4, C.green);

    const title = this.add.text(w / 2, h * 0.24, 'HERO RESCUED!', {
      fontFamily: 'Arial Black, Arial', fontSize: '30px', color: HEX.green,
    }).setOrigin(0.5);
    title.setStroke('#0d3018', 6);
    this.tweens.add({ targets: title, scale: 1.08, yoyo: true, repeat: -1, duration: 900 });

    // Stars
    const starY = h * 0.36;
    for (let i = 0; i < 3; i++) {
      const filled = i < d.stars;
      const star = this.add.star(w / 2 - 60 + i * 60, starY, 5, 14, 28, filled ? C.gold : 0x333a5a);
      star.setStrokeStyle(2, filled ? C.pinHandleShade : 0x222a44);
      star.setScale(0);
      this.tweens.add({ targets: star, scale: 1, duration: 300, delay: 200 + i * 200, ease: 'Back.easeOut',
        onStart: () => { if (filled) SFX.coin(); } });
    }

    // Stats
    this.add.text(w / 2, h * 0.48, `⏱ ${d.time}s     🪙 +${d.coins}`, {
      fontFamily: 'Arial', fontSize: '18px', color: HEX.text,
    }).setOrigin(0.5);

    const isLast = d.level >= LEVELS.length;
    // Buttons
    if (!isLast) {
      this.makeBtn(w / 2, h * 0.6, 200, 56, 'NEXT LEVEL', C.green, '#0d3018', () => {
        SFX.click();
        this.scene.start('GameScene', { level: d.level + 1 });
      });
    } else {
      this.add.text(w / 2, h * 0.6, 'ALL LEVELS COMPLETE! 🎉', {
        fontFamily: 'Arial Black, Arial', fontSize: '16px', color: HEX.gold,
      }).setOrigin(0.5);
    }
    this.makeBtn(w / 2 - 56, h * 0.7, 100, 50, 'REPLAY', C.panelLight, HEX.text, () => {
      SFX.click();
      this.scene.start('GameScene', { level: d.level });
    });
    this.makeBtn(w / 2 + 56, h * 0.7, 100, 50, 'HOME', C.panelLight, HEX.text, () => {
      SFX.click();
      this.scene.start('MenuScene');
    });
  }

  buildLose(d) {
    const w = this.scale.width, h = this.scale.height;

    const panel = this.add.rectangle(w / 2, h / 2, w * 0.86, h * 0.5, C.panel);
    panel.setStrokeStyle(4, C.red);

    const title = this.add.text(w / 2, h * 0.34, 'TRY AGAIN', {
      fontFamily: 'Arial Black, Arial', fontSize: '32px', color: HEX.red,
    }).setOrigin(0.5);
    title.setStroke('#5a1020', 6);

    // sad hero
    const hero = new Hero(this, w / 2, h * 0.44, this.save.hero || 'boy');
    hero.setMood('worried');
    hero.container.setScale(1.3);

    this.add.text(w / 2, h * 0.52, d.reason || 'The hero was hurt!', {
      fontFamily: 'Arial', fontSize: '15px', color: HEX.muted,
    }).setOrigin(0.5);

    this.makeBtn(w / 2 - 60, h * 0.62, 110, 54, 'RESTART', C.red, '#fff', () => {
      SFX.click();
      this.scene.start('GameScene', { level: d.level });
    });
    this.makeBtn(w / 2 + 60, h * 0.62, 110, 54, 'HOME', C.panelLight, HEX.text, () => {
      SFX.click();
      this.scene.start('MenuScene');
    });
  }

  update(time, delta) {
    if (this.stars) {
      const dt = delta / 1000;
      this.stars.forEach(s => {
        s.twT += dt * 2.5;
        s.setAlpha(0.2 + Math.abs(Math.sin(s.twT)) * 0.4);
      });
    }
  }

  makeBtn(x, y, bw, bh, label, color, txtColor, cb) {
    const c = this.add.container(x, y);
    const shadow = this.add.rectangle(0, 3, bw, bh, 0x000000, 0.35).setOrigin(0.5);
    const bg = this.add.rectangle(0, 0, bw, bh, color);
    bg.setStrokeStyle(3, 0xffffff, 0.3);
    const t = this.add.text(0, 0, label, {
      fontFamily: 'Arial Black, Arial', fontSize: '17px', fontStyle: 'bold', color: txtColor,
    }).setOrigin(0.5);
    c.add([shadow, bg, t]);
    c.setSize(bw, bh);
    c.setInteractive(new Phaser.Geom.Rectangle(-bw / 2, -bh / 2, bw, bh), Phaser.Geom.Rectangle.Contains);
    c.on('pointerdown', () => { c.setScale(0.93); if (navigator.vibrate) navigator.vibrate(10); });
    c.on('pointerup', () => { this.tweens.add({ targets: c, scale: 1, duration: 80 }); cb(); });
    c.on('pointerout', () => c.setScale(1));
    return c;
  }
}
