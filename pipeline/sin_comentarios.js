// The script without its comments, for the published site (build.py; ~107 KB less to download, compressed, of ~286 in
// December 2026): stdin -> stdout. Every line stays where it was, so that a line of dist/assets/app.<hash>.js is still
// the same line of build.py's script() (build.py --where, tools/profile.py, tools/check.py), and so do the lines
// `// ---- src/js/<file> ----`, which say in the browser where the code comes from. The rest of the code is not touched:
// names, spaces and strings are the ones of src/js/. acorn (package.json) finds the comments, since // and /* also
// appear in strings, templates and regular expressions.
const acorn = require('acorn'), src = require('fs').readFileSync(0, 'utf8');
let out = '', at = 0;
acorn.parse(src, {ecmaVersion: 'latest', onComment(block, text, start, end) {
  if (!block && text.startsWith(' ---- src/')) return;
  const eol = end === src.length || src[end] === '\n', code = src.slice(at, start);
  out += eol ? code.replace(/[ \t]+$/, '') : code;
  out += src.slice(start, end).replace(/[^\n]/g, '') || (eol ? '' : ' ');
  at = end;
}});
process.stdout.write(out + src.slice(at));
