// ════════════════════════════════════════════════════════════════════════
// GAME SCENE — the puzzle board, pins, particles, physics, win/lose
// ════════════════════════════════════════════════════════════════════════

class GameScene extends Phaser.Scene {
  constructor() { super('GameScene'); }

  init(data) {
    this.levelIdx = (data && data.level) ? data.level : 1;
    if (this.levelIdx > LEVELS.length) this.levelIdx = LEVELS.length;
  }

  create() {
    this.save = loadSave();
    const w = this.scale.width, h = this.scale.height;
    this.W = w; this.H = h;
    this.physics.world.gravity.y = GRAVITY;

    this.spec = LEVELS[this.levelIdx - 1];
    this.particles = [];
    this.pins = [];
    this.pulls = 0;
    this.collected = 0;
    this.ended = false;
    this.startTime = this.time.now;
    this.released = false;

    // Board geometry
    this.boardX = w * 0.08;
    this.boardY = h * 0.16;
    this.boardW = w * 0.84;
    this.boardH = h * 0.66;

    this.drawBg();
    this.drawTopBar();
    this.buildBoard();

    // Particle vs pin/funnel collisions set up after creation
    this.input.addPointer(2);
  }

  drawBg() {
    const w = this.scale.width, h = this.scale.height;
    const g = this.add.graphics();
    g.fillGradientStyle(C.bgGrad, C.bgGrad, C.bg, C.bg, 1);
    g.fillRect(0, 0, w, h);
  }

  drawTopBar() {
    const w = this.scale.width;
    // Menu button (left)
    this.menuBtn = this.makeIconButton(46, 36, '≡', () => {
      SFX.click();
      this.scene.start('MenuScene');
    });
    // Level label (center)
    this.add.text(w / 2, 36, `LEVEL ${this.levelIdx}`, {
      fontFamily: 'Arial Black, Arial', fontSize: '22px', color: HEX.text,
    }).setOrigin(0.5);
    // Restart button (right)
    this.makeIconButton(w - 46, 36, '↻', () => {
      SFX.click();
      this.scene.restart({ level: this.levelIdx });
    });

    // Goal indicator
    this.goalText = this.add.text(w / 2, 64, this.goalString(), {
      fontFamily: 'Arial', fontSize: '14px', color: HEX.blue,
    }).setOrigin(0.5);

    // Pulls counter
    this.pullText = this.add.text(w / 2, 84, `Pin pulls: 0  (best in ${this.spec.minPulls})`, {
      fontFamily: 'Arial', fontSize: '12px', color: HEX.muted,
    }).setOrigin(0.5);
  }

  goalString() {
    return `Collect ${this.spec.goal} water 💧`;
  }

  makeIconButton(x, y, label, cb) {
    const c = this.add.container(x, y);
    const bg = this.add.circle(0, 0, 26, C.panel);
    bg.setStrokeStyle(2.5, C.blue);
    const t = this.add.text(0, 0, label, { fontFamily: 'Arial Black, Arial', fontSize: '26px', color: HEX.text }).setOrigin(0.5);
    c.add([bg, t]);
    c.setSize(64, 64);
    c.setInteractive(new Phaser.Geom.Circle(0, 0, 32), Phaser.Geom.Circle.Contains);
    c.on('pointerdown', () => { c.setScale(0.9); if (navigator.vibrate) navigator.vibrate(10); });
    c.on('pointerup', () => { this.tweens.add({ targets: c, scale: 1, duration: 80 }); cb(); });
    c.on('pointerout', () => c.setScale(1));
    return c;
  }

  norm(nx, ny) {
    return {
      x: this.boardX + nx * this.boardW,
      y: this.boardY + ny * this.boardH,
    };
  }

  buildBoard() {
    const bx = this.boardX, by = this.boardY, bw = this.boardW, bh = this.boardH;

    // Metallic board frame
    const frameShadow = this.add.rectangle(bx + bw / 2 + 3, by + bh / 2 + 4, bw + 16, bh + 16, 0x000000, 0.35);
    const frame = this.add.rectangle(bx + bw / 2, by + bh / 2, bw + 12, bh + 12, C.board);
    frame.setStrokeStyle(4, C.boardLight);
    const inner = this.add.rectangle(bx + bw / 2, by + bh / 2, bw, bh, C.boardEdge, 0.4);

    // Side pipes (silver vertical channels)
    const pipeG = this.add.graphics();
    pipeG.fillStyle(C.pipe, 1);
    pipeG.fillRect(bx - 4, by, 6, bh);
    pipeG.fillRect(bx + bw - 2, by, 6, bh);

    // Physics world bounds inside board (only side walls + floor catch)
    this.physics.world.setBounds(bx - 30, by - 80, bw + 60, this.H - by + 200);

    // Side walls (so particles bounce within board area)
    this.leftWall = this.add.rectangle(bx - 8, by + bh / 2, 8, bh + 200, 0x000000, 0);
    this.rightWall = this.add.rectangle(bx + bw + 8, by + bh / 2, 8, bh + 200, 0x000000, 0);
    this.physics.add.existing(this.leftWall, true);
    this.physics.add.existing(this.rightWall, true);

    // Funnels
    this.funnels = [];
    (this.spec.funnels || []).forEach(f => {
      const p = this.norm(f.x, f.y);
      const len = f.len * bw;
      const fn = new Funnel(this, p.x, p.y, f.dir, len);
      this.funnels.push(fn);
    });

    // Pins
    this.spec.pins.forEach((pinDef, i) => {
      const p = this.norm(pinDef.x, pinDef.y);
      const pin = new Pin(this, p.x, p.y, pinDef.orient, i);
      this.pins.push(pin);
    });

    // Drains (hazard escape zones)
    this.drains = [];
    (this.spec.drains || []).forEach(d => {
      const p = this.norm(d.x, 0.96);
      const dr = new Drain(this, p.x, p.y, bw * 0.12);
      this.drains.push(dr);
    });

    // Hero at bottom center, inside a catch basin
    const heroPos = this.norm(0.5, 1.02);
    this.heroY = heroPos.y;
    const basin = this.add.rectangle(heroPos.x, heroPos.y + 24, 80, 14, C.pipeShade);
    basin.setStrokeStyle(2, C.pipeDark);
    this.hero = new Hero(this, heroPos.x, heroPos.y, this.save.hero || 'boy');

    // Emitters: spawn particles at their source positions, held by their pins.
    // Particles spawn near top above their first blocking pin.
    this.spawnEmitters();

    // Collisions
    this.particleGroupSetup();
  }

  spawnEmitters() {
    this.spec.emitters.forEach((em, ei) => {
      const sx = this.boardX + em.x * this.boardW;
      for (let i = 0; i < em.count; i++) {
        const px = sx + Phaser.Math.Between(-10, 10);
        const py = this.boardY + 14 + i * (PARTICLE_R * 2.2);
        const part = new Particle(this, px, py, em.type);
        // Hold them suspended (no gravity) until something below opens
        this.particles.push(part);
      }
    });
  }

  particleGroupSetup() {
    // Build colliders between every particle and the pins/funnels/walls.
    this.pins.forEach(pin => {
      this.particles.forEach(part => {
        this.physics.add.collider(part.gfx, pin.blocker);
      });
    });
    this.funnels.forEach(fn => {
      this.particles.forEach(part => {
        this.physics.add.collider(part.gfx, fn.rect);
      });
    });
    this.particles.forEach(part => {
      this.physics.add.collider(part.gfx, this.leftWall);
      this.physics.add.collider(part.gfx, this.rightWall);
    });
    // particle-particle soft collision
    const bodies = this.particles.map(p => p.gfx);
    this.physics.add.collider(bodies, bodies);
  }

  tryPullPin(pin) {
    if (this.ended) return;
    if (pin.pulled || pin.animating) return;
    const ok = pin.pull();
    if (ok) {
      this.pulls++;
      this.pullText.setText(`Pin pulls: ${this.pulls}  (best in ${this.spec.minPulls})`);
      this.released = true;
      // Hero gets worried if hazards are now moving
      const hazardLoose = this.particles.some(p => !p.dead && p.type !== 'water' && p.gfx.body && p.gfx.body.velocity.y > 50);
      if (hazardLoose) this.hero.setMood('worried');
    }
  }

  spawnSplash(x, y, color) {
    for (let i = 0; i < 8; i++) {
      const d = this.add.circle(x, y, Phaser.Math.Between(3, 6), color, 0.9);
      const ang = Phaser.Math.FloatBetween(-Math.PI, 0);
      this.tweens.add({
        targets: d,
        x: x + Math.cos(ang) * Phaser.Math.Between(20, 50),
        y: y + Math.sin(ang) * Phaser.Math.Between(20, 50),
        alpha: 0, scale: 0.2, duration: 450,
        onComplete: () => d.destroy(),
      });
    }
  }

  confetti() {
    const w = this.scale.width;
    for (let i = 0; i < 40; i++) {
      const cols = [C.gold, C.green, C.blue, C.lavaLight, 0xff8fc4];
      const c = this.add.rectangle(Phaser.Math.Between(0, w), -10, 8, 12, Phaser.Utils.Array.GetRandom(cols));
      c.setRotation(Math.random() * 3.14);
      this.tweens.add({
        targets: c, y: this.H + 20, angle: Phaser.Math.Between(180, 540),
        x: c.x + Phaser.Math.Between(-40, 40),
        duration: Phaser.Math.Between(1200, 2200), ease: 'Quad.easeIn',
        onComplete: () => c.destroy(),
      });
    }
  }

  win() {
    if (this.ended) return;
    this.ended = true;
    SFX.win();
    this.hero.celebrate();
    this.confetti();

    // Stars: 3 if within minPulls, 2 if +1, else 1
    let stars = 1;
    if (this.pulls <= this.spec.minPulls) stars = 3;
    else if (this.pulls <= this.spec.minPulls + 1) stars = 2;

    const timeSec = Math.floor((this.time.now - this.startTime) / 1000);
    const coins = 20 + stars * 15 + Math.max(0, 20 - timeSec);

    // Save progress
    const prevStars = this.save.stars[this.levelIdx] || 0;
    this.save.stars[this.levelIdx] = Math.max(prevStars, stars);
    if (this.levelIdx + 1 > this.save.unlocked && this.levelIdx < LEVELS.length) {
      this.save.unlocked = this.levelIdx + 1;
    }
    this.save.coins = (this.save.coins || 0) + coins;
    writeSave(this.save);

    this.time.delayedCall(900, () => {
      this.scene.start('GameOverScene', {
        result: 'win', level: this.levelIdx, stars, time: timeSec, coins,
      });
    });
  }

  lose(reason) {
    if (this.ended) return;
    this.ended = true;
    SFX.gameover();
    if (navigator.vibrate) navigator.vibrate([30, 30, 60]);
    this.hero.setMood('worried');
    // screen shake
    this.cameras.main.shake(400, 0.012);
    this.time.delayedCall(700, () => {
      this.scene.start('GameOverScene', {
        result: 'lose', level: this.levelIdx, reason,
      });
    });
  }

  update(time, delta) {
    const dt = delta / 1000;
    if (this.hero) this.hero.update(dt);

    // Release gravity once a pin is pulled (held until first pull)
    this.particles.forEach(p => {
      if (p.dead) return;
      const body = p.gfx.body;
      if (body) {
        body.setAllowGravity(this.released);
      }
      p.update(dt);
    });

    if (this.ended) return;

    const heroX = this.hero.container.x;
    const heroY = this.heroY;
    const reachY = heroY - 4;

    for (let i = this.particles.length - 1; i >= 0; i--) {
      const p = this.particles[i];
      if (p.dead) continue;
      const g = p.gfx;

      // Reached hero zone?
      if (g.y >= reachY - 18 && Math.abs(g.x - heroX) < 46) {
        if (p.type === 'water') {
          this.collected++;
          SFX.splash();
          this.spawnSplash(g.x, g.y, C.waterLight);
          p.destroy();
          this.particles.splice(i, 1);
          this.goalText.setText(`Water: ${this.collected} / ${this.spec.goal}`);
          if (this.collected >= this.spec.goal) {
            this.win();
            return;
          }
          continue;
        } else {
          // hazard touched hero
          if (p.type === 'lava') SFX.sizzle(); else SFX.bubble();
          this.spawnSplash(g.x, g.y, p.light);
          this.lose(p.type === 'lava' ? 'The lava reached the hero!' : 'The poison touched the hero!');
          return;
        }
      }

      // Fell into a drain (safe escape for hazards)
      let drained = false;
      (this.spec.drains || []).forEach(d => {
        const dx = this.boardX + d.x * this.boardW;
        if (Math.abs(g.x - dx) < this.boardW * 0.08 && g.y > this.boardY + this.boardH * 0.9) {
          drained = true;
        }
      });
      if (drained && g.y > this.boardY + this.boardH) {
        if (p.type !== 'water') {
          this.spawnSplash(g.x, g.y, p.base);
        }
        p.destroy();
        this.particles.splice(i, 1);
        continue;
      }

      // Fell off bottom entirely
      if (g.y > this.H + 60) {
        p.destroy();
        this.particles.splice(i, 1);
      }
    }

    // Stall check: if released, all motion settled, and not enough water → can restart manually
    // (handled by restart button; no auto-lose to avoid frustration)
  }
}
