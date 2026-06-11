// MAIN — Phaser config. Arcade physics enabled for particle gravity.

new Phaser.Game({
  type: Phaser.AUTO,
  parent: 'game',
  backgroundColor: HEX.bg,
  scale: {
    mode: Phaser.Scale.RESIZE,
    autoCenter: Phaser.Scale.CENTER_BOTH,
  },
  physics: {
    default: 'arcade',
    arcade: { gravity: { y: 0 }, debug: false },
  },
  scene: [BootScene, MenuScene, GameScene, GameOverScene],
});
