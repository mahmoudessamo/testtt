// HELPERS — slot reserved for cross-cutting utilities. THIS FILE IS LOCKED.
//
// The locked HTML shell already defines window.SFX, window.makeSfx, and
// window.notifyNative as globals BEFORE any .gjs file runs. They are
// available everywhere — call SFX.jump(), SFX.coin(), notifyNative({...}),
// etc. from any .gjs without imports.
//
// DO NOT write `const SFX = ...`, `let SFX = ...`, or `var SFX = ...` in
// any .gjs file — those declarations shadow the shell's audio system for
// the entire concatenated script and silently silence the game. Use
// property assignment instead to add new presets:
//
//   SFX.bounce = makeSfx([,, 1200, 0.02, 0.05, 0.2, 1, 2,,,,,,,,, 0.05]);
//
// from anywhere (constants.gjs is a fine place for custom presets).
