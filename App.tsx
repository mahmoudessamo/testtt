import React, { useRef } from 'react';
import { Platform, StyleSheet } from 'react-native';
import { StatusBar } from 'expo-status-bar';
import { SafeAreaProvider, SafeAreaView } from 'react-native-safe-area-context';
import { WebView } from 'react-native-webview';

import constantsCode from './assets/game/constants.gjs';
import helpersCode from './assets/game/helpers.gjs';
import entitiesCode from './assets/game/entities.gjs';
import sceneBootCode from './assets/game/scene-boot.gjs';
import sceneMenuCode from './assets/game/scene-menu.gjs';
import sceneGameCode from './assets/game/scene-game.gjs';
import sceneGameOverCode from './assets/game/scene-gameover.gjs';
import mainCode from './assets/game/main.gjs';

const COLORS = {
  background: '#0f1024',
  accent: '#ff5d8f',
};

/**
 * App entry — LOCKED. DO NOT EDIT.
 *
 * Architecture:
 *  - The 8 .gjs files under assets/game/ are imported as raw strings
 *    (the Metro transformer wraps each one's text as `module.exports = "..."`).
 *  - We concatenate them in fixed load order, build a line map back to the
 *    original .gjs file:line, and drop the result into one <script> block
 *    inside an HTML shell.
 *  - The shell goes to react-native-webview on native or an <iframe> on web.
 *  - Phaser loads from CDN before any .gjs runs, so the Phaser global is
 *    always available.
 *  - All inlined .gjs files share ONE global scope; a const in constants.gjs
 *    is visible in scene-game.gjs without imports.
 *  - The diagnostic overlay translates runtime errors back to the .gjs file
 *    that contains the bug, so the AI can fix the right line.
 */
const SECTIONS: { name: string; code: string }[] = [
  { name: 'constants.gjs', code: constantsCode },
  { name: 'helpers.gjs', code: helpersCode },
  { name: 'entities.gjs', code: entitiesCode },
  { name: 'scene-boot.gjs', code: sceneBootCode },
  { name: 'scene-menu.gjs', code: sceneMenuCode },
  { name: 'scene-game.gjs', code: sceneGameCode },
  { name: 'scene-gameover.gjs', code: sceneGameOverCode },
  { name: 'main.gjs', code: mainCode },
];

const SEPARATOR = '\n\n// ----------------------------------------------------------\n\n';

// Defend against three classes of bug that turn valid JS into iframe-level
// SyntaxErrors:
//   1. A literal `</script>` anywhere in the source (even in a string or
//      comment) makes the iframe's HTML parser close the embedded script
//      tag early, truncating the JS to a syntax error.
//   2. Smart quotes (curly U+2018 U+2019 U+201C U+201D) from AI output look
//      identical to ASCII quotes in the editor but throw "Invalid or
//      unexpected token".
//   3. Non-breaking spaces (U+00A0) where regular spaces should be — same
//      symptom, invisible cause.
//
// (1) is a parser problem we MUST escape. (2) and (3) we normalise so the
// game keeps running rather than dying on a character the AI couldn't see.
const SMART_SINGLES = /[\u2018\u2019\u201a\u201b]/g;
const SMART_DOUBLES = /[\u201c\u201d\u201e\u201f]/g;
const NBSP = /\u00a0/g;
function normalise(src: string): string {
  return src
    .replace(/<\/script/gi, '<\\/script')
    .replace(SMART_SINGLES, "'")
    .replace(SMART_DOUBLES, '"')
    .replace(NBSP, ' ');
}

// Build FULL_SCRIPT AND a line map that points each FULL_SCRIPT line back to
// its original .gjs file:line. The error overlay uses this map to translate
// "about:srcdoc:824" into "scene-game.gjs:42" — the file the AI must fix.
// Entries are { f: filename, l: line } for source lines, null for separator
// lines between sections.
type SourceLoc = { f: string; l: number };
const SOURCE_LINE_MAP: (SourceLoc | null)[] = [];
const NORMALISED_SOURCES: Record<string, string> = {};
const combinedLines: string[] = [];

SECTIONS.forEach((part, i) => {
  const normalised = normalise(part.code);
  NORMALISED_SOURCES[part.name] = normalised;

  if (i > 0) {
    const sepLines = SEPARATOR.split('\n');
    // First sep element joins the prior section's last line — no new line.
    if (combinedLines.length > 0) {
      combinedLines[combinedLines.length - 1] += sepLines[0];
    }
    for (let k = 1; k < sepLines.length; k++) {
      combinedLines.push(sepLines[k]);
      SOURCE_LINE_MAP.push(null);
    }
  }

  const codeLines = normalised.split('\n');
  if (combinedLines.length > 0) {
    combinedLines[combinedLines.length - 1] += codeLines[0];
    SOURCE_LINE_MAP[SOURCE_LINE_MAP.length - 1] = { f: part.name, l: 1 };
  } else {
    combinedLines.push(codeLines[0]);
    SOURCE_LINE_MAP.push({ f: part.name, l: 1 });
  }
  for (let k = 1; k < codeLines.length; k++) {
    combinedLines.push(codeLines[k]);
    SOURCE_LINE_MAP.push({ f: part.name, l: k + 1 });
  }
});

const FULL_SCRIPT = combinedLines.join('\n');

// Encode data for safe injection inside an inline <script>. JSON.stringify
// alone is not enough — a literal `</script>` inside any string would still
// close the surrounding script tag, so we escape it the same way we escape
// FULL_SCRIPT itself.
function encodeForScript(data: unknown): string {
  return JSON.stringify(data).replace(/<\//g, '<\\/');
}

const SOURCES_JSON = encodeForScript(NORMALISED_SOURCES);
const MAP_JSON = encodeForScript(SOURCE_LINE_MAP);

// The HTML body up to (and including) the opening <script> tag for FULL_SCRIPT.
// FULL_SCRIPT's first line lands on the line immediately after — we compute
// that srcdoc line number and inject it as a global so the resolver can
// translate `e.lineno` back to a FULL_SCRIPT-relative line.
const HTML_HEAD = `<!DOCTYPE html>
<html lang="en">
  <head>
    <meta charset="utf-8" />
    <meta
      name="viewport"
      content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover"
    />
    <title>Game</title>
    <style>
      html, body {
        margin: 0;
        padding: 0;
        width: 100%;
        height: 100%;
        background: ${COLORS.background};
        overflow: hidden;
        -webkit-tap-highlight-color: transparent;
        touch-action: none;
      }
      #game { width: 100vw; height: 100vh; }
      canvas { display: block; }
      #__lussa_status {
        position: fixed;
        top: 8px;
        left: 8px;
        right: 8px;
        padding: 10px 12px;
        border-radius: 6px;
        background: rgba(220, 38, 38, 0.95);
        color: #fff;
        font: 12px/1.4 ui-monospace, SFMono-Regular, Menlo, monospace;
        white-space: pre-wrap;
        word-break: break-word;
        z-index: 9999;
        display: none;
      }
    </style>
    <script>
      // Polyfill localStorage / sessionStorage for native WebView contexts.
      // When the iframe is loaded from srcDoc on web it has a real origin and
      // Storage works. Inside react-native-webview with source from raw html
      // the document has no origin and accessing window.localStorage throws
      // SecurityError. The AI cannot see that ahead of time, so we transparently
      // swap in an in-memory shim whenever real storage is inaccessible — games
      // that "save" high scores keep working; the score just does not persist
      // across launches on native (same as opening an incognito tab).
      (function () {
        function makeMemStorage() {
          var data = {};
          return {
            getItem: function (k) {
              return Object.prototype.hasOwnProperty.call(data, k) ? data[k] : null;
            },
            setItem: function (k, v) { data[k] = String(v); },
            removeItem: function (k) { delete data[k]; },
            clear: function () { data = {}; },
            key: function (i) { return Object.keys(data)[i] || null; },
            get length() { return Object.keys(data).length; },
          };
        }
        function patchIfBroken(name) {
          try {
            window[name].getItem('__lussa_storage_test__');
          } catch (e) {
            try {
              Object.defineProperty(window, name, {
                value: makeMemStorage(),
                writable: false,
                configurable: true,
              });
            } catch (ignored) {
              window[name] = makeMemStorage();
            }
          }
        }
        patchIfBroken('localStorage');
        patchIfBroken('sessionStorage');
      })();
    </script>
    <script src="https://cdn.jsdelivr.net/npm/phaser@3.80.1/dist/phaser.min.js"
            onerror="window.__lussa_phaser_failed = true"></script>
    <script src="https://cdn.jsdelivr.net/npm/zzfx@1.1.8/ZzFX.min.js"
            onerror="window.__lussa_zzfx_failed = true"></script>
    <script>
      /*
       * SFX namespace + makeSfx helper, plus a one-shot iOS/WebView audio
       * unlock. Defined at the SHELL level so the AI cannot wipe them by
       * regenerating .gjs files. Game code calls SFX.jump(), SFX.coin()
       * etc. To extend: SFX.bounce = makeSfx([...zzfxParams]) (property
       * assignment ONLY -- never "const SFX = ..." or "let SFX = ..."
       * which shadow this object from the AI script scope and silence
       * the game).
       *
       * iOS / WebView quirk: AudioContext starts in 'suspended' state
       * until the first user gesture. ZzFX tries to resume() on each call,
       * but on iOS the resume must happen INSIDE a gesture handler. The
       * unlock IIFE attaches a one-shot capture-phase listener on
       * pointerdown / touchstart / keydown that fires a silent zzfx() to
       * wake the AudioContext, then detaches itself.
       */
      window.makeSfx = function (params) {
        return function () {
          try {
            if (typeof zzfx === 'function') {
              zzfx.apply(null, params);
            }
          } catch (ignored) {}
        };
      };

      // Bridge to native RN (no-op on web where there is no parent).
      window.notifyNative = function (message) {
        try {
          if (window.ReactNativeWebView) {
            window.ReactNativeWebView.postMessage(JSON.stringify(message));
          }
        } catch (ignored) {}
      };

      var SHELL_SFX = {
        jump:      makeSfx([,, 100, 0.05, 0.02, 0.2, 1, 2,,,,,,,,, 0.1]),
        shoot:     makeSfx([,, 925, 0.04, 0.3, 0.6, 1, 0.3,, 6.27, -184, 0.09, 0.17]),
        dash:      makeSfx([,, 200, 0.02, 0.05, 0.1, 1, 1.5,, -10,,,,,,, 0.05]),
        coin:      makeSfx([,, 1675,, 0.06, 0.24, 1, 1.82,,, 837, 0.06]),
        hit:       makeSfx([,, 925, 0.04, 0.3, 0.6, 1, 0.3,, 6.27, -184, 0.09, 0.17]),
        explosion: makeSfx([,, 1.99,,, 0.06, 1, 2.05,, -23,,, 0.16, 1,, 0.1]),
        powerup:   makeSfx([,, 539, 0, 0.04, 0.29, 1, 1.92,,, 567, 0.02, 0.02,,,, 0.04]),
        click:     makeSfx([,, 200, 0.01, 0.01, 0.05, 1, 1,,,,,,,,, 0.05]),
        select:    makeSfx([,, 700, 0.01, 0.02, 0.04, 1, 1.5,,,,,,,,, 0.05]),
        win:       makeSfx([,, 540, 0, 0.16, 0.47, 1, 1.4,,,, 0.05, 0.02,,,, 0.04]),
        gameover:  makeSfx([,, 253, 0.13, 0.31, 0.32, 2, 1.27,,,,,, 0.6,, 0.17, 0.04]),
        bounce:    makeSfx([,, 1200, 0.02, 0.05, 0.2, 1, 2,,,,,,,,, 0.05]),
        pop:       makeSfx([,, 800, 0.005, 0.01, 0.08, 1, 1.5,,,,,,,,, 0.04]),
      };

      // Natural-language synonyms — common game-event names the AI tends
      // to reach for. Each alias points at the closest canonical preset.
      SHELL_SFX.flap    = SHELL_SFX.jump;
      SHELL_SFX.flutter = SHELL_SFX.jump;
      SHELL_SFX.whoosh  = SHELL_SFX.dash;
      SHELL_SFX.score   = SHELL_SFX.coin;
      SHELL_SFX.ding    = SHELL_SFX.coin;
      SHELL_SFX.pickup  = SHELL_SFX.coin;
      SHELL_SFX.collect = SHELL_SFX.coin;
      SHELL_SFX.thud    = SHELL_SFX.hit;
      SHELL_SFX.crash   = SHELL_SFX.hit;
      SHELL_SFX.damage  = SHELL_SFX.hit;
      SHELL_SFX.boom    = SHELL_SFX.explosion;
      SHELL_SFX.die     = SHELL_SFX.gameover;
      SHELL_SFX.lose    = SHELL_SFX.gameover;
      SHELL_SFX.death   = SHELL_SFX.gameover;
      SHELL_SFX.victory = SHELL_SFX.win;
      SHELL_SFX.levelup = SHELL_SFX.powerup;
      SHELL_SFX.tap     = SHELL_SFX.click;
      SHELL_SFX.button  = SHELL_SFX.click;

      window.SFX = SHELL_SFX;

      (function () {
        var unlocked = false;
        function unlock() {
          if (unlocked) return;
          unlocked = true;
          try {
            if (typeof zzfx === 'function') zzfx();
          } catch (ignored) {}
          window.removeEventListener('pointerdown', unlock, true);
          window.removeEventListener('touchstart', unlock, true);
          window.removeEventListener('keydown', unlock, true);
        }
        window.addEventListener('pointerdown', unlock, true);
        window.addEventListener('touchstart', unlock, true);
        window.addEventListener('keydown', unlock, true);
      })();
    </script>
    <script>
      window.__LUSSA_SOURCES = __SOURCES_JSON__;
      window.__LUSSA_SOURCE_MAP = __MAP_JSON__;
      window.__LUSSA_FIRST_SCRIPT_LINE = __FIRST_LINE__;
    </script>
    <script>
      function __lussa_show(msg) {
        var el = document.getElementById('__lussa_status');
        if (!el) return;
        var line = document.createElement('div');
        line.textContent = '• ' + msg;
        el.appendChild(line);
        el.style.display = 'block';
      }
      function __lussa_resolve(srcdocLineno) {
        if (!srcdocLineno) return null;
        var firstLine = window.__LUSSA_FIRST_SCRIPT_LINE;
        var map = window.__LUSSA_SOURCE_MAP;
        if (!firstLine || !map) return null;
        var idx = srcdocLineno - firstLine;
        if (idx < 0 || idx >= map.length) return null;
        return map[idx];
      }
      function __lussa_show_source_context(loc) {
        if (!loc) return false;
        var sources = window.__LUSSA_SOURCES || {};
        var src = sources[loc.f];
        if (!src) return false;
        var lines = src.split('\\n');
        var idx = (loc.l - 1) | 0;
        var out = [];
        var from = Math.max(0, idx - 3);
        var to = Math.min(lines.length - 1, idx + 3);
        for (var i = from; i <= to; i++) {
          var marker = (i === idx) ? '➤ ' : '  ';
          out.push(marker + (i + 1) + ': ' + (lines[i] || '').slice(0, 240));
        }
        if (!out.length) return false;
        __lussa_show(loc.f + ':' + loc.l + '\\n' + out.join('\\n'));
        return true;
      }
      function __lussa_show_srcdoc_fallback(srcdocLineno) {
        if (!srcdocLineno) return;
        try {
          var src = document.documentElement.outerHTML;
          var lines = src.split('\\n');
          var idx = srcdocLineno - 2;
          var out = [];
          var from = Math.max(0, idx - 3);
          var to = Math.min(lines.length - 1, idx + 3);
          for (var i = from; i <= to; i++) {
            var marker = (i === idx) ? '➤ ' : '  ';
            out.push(marker + (i + 1) + ': ' + (lines[i] || '').slice(0, 240));
          }
          if (out.length) {
            __lussa_show('Source near error (could not map to .gjs file):\\n' + out.join('\\n'));
          }
        } catch (ignored) {}
      }
      window.addEventListener('error', function (e) {
        var loc = __lussa_resolve(e.lineno);
        var msg = 'Runtime error: ' + (e.message || 'unknown');
        if (loc) {
          msg += ' (' + loc.f + ':' + loc.l + ')';
        } else if (e.filename) {
          msg += ' (' + e.filename + ':' + e.lineno + ')';
        }
        __lussa_show(msg);
        if (!__lussa_show_source_context(loc)) {
          __lussa_show_srcdoc_fallback(e.lineno);
        }
      });
      window.addEventListener('unhandledrejection', function (e) {
        var r = e.reason || {};
        __lussa_show('Unhandled promise rejection: ' + (r.message || r));
      });
      window.addEventListener('load', function () {
        setTimeout(function () {
          if (window.__lussa_phaser_failed) {
            __lussa_show('Phaser CDN failed to load — check network / CSP.');
            return;
          }
          if (typeof Phaser === 'undefined') {
            __lussa_show('Phaser global is missing — CDN script did not run.');
            return;
          }

          // Canvas exists somewhere? Check #game first, then the body fallback.
          var gameCanvas = document.querySelector('#game canvas');

          if (gameCanvas) {
            // All good — game is rendering. No diagnostic needed.
            return;
          }

          var anyCanvas = document.querySelector('canvas');
          var gamesArr = (window.Phaser && Phaser.GAMES) ? Phaser.GAMES : [];

          /*
           * Branch the message based on WHICH part of the pipeline failed.
           * Past iterations rewrote scene-menu.gjs because the diagnostic
           * pointed only at main.gjs vaguely; now we name the exact problem
           * so the AI fixes the right file.
           */
          if (anyCanvas) {
            // Canvas exists but not in #game — main.gjs parent config is
            // wrong (forgot the "game" parent or used a different selector).
            __lussa_show(
              'Phaser created a canvas, but NOT inside the #game container. ' +
              'Fix main.gjs: in the new Phaser.Game({...}) config, set parent: "game" so the canvas lands in the right element.'
            );
            return;
          }

          if (gamesArr.length === 0) {
            // No canvas anywhere AND no Phaser.Game instance — the
            // "new Phaser.Game(...)" line in main.gjs never executed.
            // Either main.gjs is empty, or an earlier .gjs threw before
            // reaching main.gjs.
            __lussa_show(
              'Phaser.GAMES is empty — new Phaser.Game(...) NEVER RAN. ' +
              'Fix in main.gjs (NOT scene-menu.gjs, NOT scene-game.gjs). ' +
              'Either main.gjs is missing its new Phaser.Game({...}) call, OR an earlier .gjs (constants/entities/scenes) threw a runtime error before main.gjs could execute — scroll up for that error.'
            );
            return;
          }

          // Phaser.GAMES has an instance but no canvas appeared. Rare —
          // happens when Phaser's auto-detect fails or scene array is empty.
          var game = gamesArr[0];
          var parentCfg = game && game.config ? game.config.parent : undefined;
          var sceneCount = game && game.scene && game.scene.scenes ? game.scene.scenes.length : 0;
          __lussa_show(
            'Phaser.Game exists but did not create a visible canvas.\n' +
            '  config.parent = ' + JSON.stringify(parentCfg) + '\n' +
            '  scene count = ' + sceneCount + '\n' +
            'Most likely fix: in main.gjs, set parent: "game" and make sure the scene array contains DEFINED classes (e.g. [BootScene, MenuScene, GameScene, GameOverScene] — no undefined entries).'
          );
        }, 1500);
      });
    </script>
  </head>
  <body>
    <div id="__lussa_status"></div>
    <div id="game"></div>
    <script>
`;

const HTML_TAIL = `
//# sourceURL=lussa-game-script.js
    </script>
  </body>
</html>`;

// FULL_SCRIPT's first source line lands on the srcdoc line after HTML_HEAD's
// last newline. (HTML_HEAD ends with "<script>\n", so the next line is line
// (newlines + 1) in the assembled document.)
const FIRST_SCRIPT_LINE = (HTML_HEAD.match(/\n/g) || []).length + 1;

// Use the function form of .replace so `$&`/`$1`/etc. inside the AI-emitted
// source can't be interpreted as replacement-pattern sequences.
const HTML =
  HTML_HEAD
    .replace('__SOURCES_JSON__', () => SOURCES_JSON)
    .replace('__MAP_JSON__', () => MAP_JSON)
    .replace('__FIRST_LINE__', () => String(FIRST_SCRIPT_LINE)) +
  FULL_SCRIPT +
  HTML_TAIL;

export default function App() {
  return (
    <SafeAreaProvider>
      <SafeAreaView style={styles.root} edges={['top', 'bottom']}>
        <StatusBar style="light" />
        <GameShell />
      </SafeAreaView>
    </SafeAreaProvider>
  );
}

function GameShell() {
  if (Platform.OS === 'web') {
    return React.createElement('iframe', {
      srcDoc: HTML,
      style: {
        border: 'none',
        width: '100%',
        height: '100%',
        backgroundColor: COLORS.background,
      },
      allow: 'autoplay',
      title: 'game',
    });
  }

  return <NativeWebView />;
}

function NativeWebView() {
  const webViewRef = useRef<WebView>(null);

  return (
    <WebView
      ref={webViewRef}
      style={styles.webview}
      source={{ html: HTML }}
      originWhitelist={['*']}
      scrollEnabled={false}
      bounces={false}
      javaScriptEnabled
      domStorageEnabled
      allowsInlineMediaPlayback
      mediaPlaybackRequiresUserAction={false}
      onMessage={(event) => {
        void event;
      }}
    />
  );
}

const styles = StyleSheet.create({
  root: {
    flex: 1,
    backgroundColor: COLORS.background,
  },
  webview: {
    flex: 1,
    backgroundColor: COLORS.background,
  },
});
