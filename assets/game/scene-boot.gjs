// BOOT SCENE — set up physics world, hand off to menu

class BootScene extends Phaser.Scene {
  constructor() { super('BootScene'); }
  create() {
    this.save = loadSave();
    this.scene.start('MenuScene');
  }
}
