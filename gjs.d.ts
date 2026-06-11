// .gjs files are plain JavaScript whose RAW CONTENT is exposed as a default
// string export by ./metro-transformer-gjs.js. App.tsx imports each game
// script as a string and concatenates them into one <script> block.
declare module '*.gjs' {
  const content: string;
  export default content;
}
