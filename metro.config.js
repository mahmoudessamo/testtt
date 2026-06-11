const { getDefaultConfig } = require('expo/metro-config');

const config = getDefaultConfig(__dirname);

/*
 * Game scripts live as plain .gjs JavaScript files under assets/game/.
 * ./metro-transformer-gjs.js wraps each one's raw contents at bundle time as
 * `module.exports = "<file contents>"`, so App.tsx imports them statically as
 * strings without the AI ever having to escape backticks or template literals.
 */
config.transformer.babelTransformerPath = require.resolve('./metro-transformer-gjs.js');
config.resolver.sourceExts = [...config.resolver.sourceExts, 'gjs'];

module.exports = config;
