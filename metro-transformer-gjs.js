/*
 * Custom Metro Babel transformer.
 *
 * For every `.gjs` file in the project, wrap its raw content as a string
 * export *before* the upstream transformer parses it. That way the game
 * scripts in assets/game/ can be plain JavaScript — the AI never has to
 * escape backticks or ${...} — and App.tsx still gets them as static
 * strings via `import code from './foo.gjs'`.
 *
 * For every other file, delegate to Expo's default babel transformer
 * unchanged.
 */
// In SDK 55 npm does not hoist `@expo/metro-config` to the top-level
// node_modules folder (it lives nested under expo/node_modules/...), so a
// plain `require('@expo/metro-config/babel-transformer')` from this file
// fails. Resolve it as if from inside the `expo` package, which always
// finds the nested copy.
const { createRequire } = require('node:module');
const expoRequire = createRequire(require.resolve('expo/package.json'));
const upstreamTransformer = expoRequire('@expo/metro-config/babel-transformer');

// Best-effort resolver for a TypeScript-stripping Babel preset. We try the
// top-level install first, then fall back to babel-preset-expo's transitive
// copy. The .gjs files are documented as plain JavaScript, but the AI often
// leaks TypeScript syntax (type annotations, generics, `as` assertions) into
// them — that throws SyntaxError when the iframe runs the script. Stripping
// types here makes the pipeline tolerant of either dialect.
let babel = null;
let tsPresetPath = null;
try {
  babel = require('@babel/core');
} catch (ignored) {}
if (babel) {
  try {
    tsPresetPath = require.resolve('@babel/preset-typescript');
  } catch (ignored) {
    try {
      const presetExpoRequire = createRequire(
        require.resolve('babel-preset-expo/package.json'),
      );
      tsPresetPath = presetExpoRequire.resolve('@babel/preset-typescript');
    } catch (alsoIgnored) {}
  }
}

function stripTypeScript(src, filename) {
  if (!babel || !tsPresetPath) return src;
  try {
    const result = babel.transformSync(src, {
      filename,
      presets: [[tsPresetPath, { allExtensions: true, isTSX: false }]],
      babelrc: false,
      configFile: false,
      sourceMaps: false,
      // Keep stripped output on the same lines as the original .gjs so the
      // runtime line-map (built in App.tsx) stays accurate.
      retainLines: true,
    });
    return result && result.code ? result.code : src;
  } catch (ignored) {
    // If stripping fails (e.g. a real JS syntax error the user must fix),
    // pass the original source through so the runtime error surfaces with
    // accurate line numbers.
    return src;
  }
}

module.exports.transform = async function transform(props) {
  if (props.filename && props.filename.endsWith('.gjs')) {
    const plainJs = stripTypeScript(props.src, props.filename);
    return upstreamTransformer.transform({
      ...props,
      src: `module.exports = ${JSON.stringify(plainJs)};`,
    });
  }

  return upstreamTransformer.transform(props);
};
