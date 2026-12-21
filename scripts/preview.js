#!/usr/bin/env node
// Usage: NODE_PATH=$(npm root -g) node scripts/preview.js [family-dir ...]   -> assets/<family-dir>.png
// Renders the README previews from the built fonts in fonts/ with the preinstalled Playwright Chromium.
const fs = require('fs'), path = require('path'), os = require('os');
const { chromium } = require('playwright');
const ROOT = path.resolve(__dirname, '..');

// Icons kept by patch_icons.sh: Powerline (+Extra), Seti, Devicons, Codicons
const ICONS = '\uE0B0 \uE0B2 \uE0A0 \uE7C5 \uEB06 \uEA84 \uEA68 \uE5FF \uEA60 \uEA85 \uE702 \uE73C \uE7A8';
const W6 = [[100, 'Thin'], [200, 'ExtraLight'], [300, 'Light'], [400, 'Regular'], [500, 'Medium'], [700, 'Bold']];
const LIGA_ROWS = ['0Oo 1lI| fn main() -> Result', 'let x => y != z === w', 'if (a <= b && c >= d) {}',
  '<=> |> <| <-> ::  www //', 'a g y 6 9 & @ $ % ?', 'fn main() { println!(); }'];
const LIGA_LAST = '->=><=>====!==>>=<|>||><-->www::...</><!--/*aab';
const FAMILIES = {
  'iosevka-pro': { name: 'Iosevka Pro', ps: 'IosevkaPro', weights: W6, rows: LIGA_ROWS, last: LIGA_LAST },
  'maple-mono-pro': { name: 'Maple Mono Pro', ps: 'MapleMonoPro', weights: W6, rows: LIGA_ROWS, last: LIGA_LAST },
  'jetbrains-mono-pro': { name: 'JetBrains Mono Pro', ps: 'JetBrainsMonoPro', weights: W6, rows: LIGA_ROWS, last: LIGA_LAST },
  'google-sans-code-pro': { name: 'Google Sans Code Pro', ps: 'GoogleSansCodePro',
    weights: [[300, 'Light'], [400, 'Regular'], [500, 'Medium'], [600, 'SemiBold'], [700, 'Bold'], [800, 'ExtraBold']],
    rows: ['0Oo 1lI| fn main() -> Result', 'let x => y != z === w', 'a g y 6 9 & @ $ % ?', 'if (a <= b && c >= d) {}',
      'fn main() { println!(); }', 'const x = 42;'], last: '|ab|cd|  \u2190 aligned' },
  'commit-mono-pro': { name: 'Commit Mono Pro', ps: 'CommitMonoPro',
    weights: [[200, 'ExtraLight'], [300, 'Light'], [400, 'Regular'], [500, 'Medium'], [600, 'SemiBold'], [700, 'Bold']],
    rows: ['0Oo 1lI| fn main() -> Result', 'let x => y != z === w', 'if (a <= b && c >= d) {}', 'a g y 6 9 & @ $ % ?',
      'moi mio imo  H:o  ... // <<<', 'fn main() { println!(); }'], last: '-> => <==< >--> <==> <-> i != n  H:H  minimum' },
};
const esc = s => s.replace(/&/g, '&amp;').replace(/</g, '&lt;');

function html(dir, f) {
  const faces = f.weights.flatMap(([w, n]) => [[w, n, 'normal'], [w, n === 'Regular' ? 'Italic' : n + 'Italic', 'italic']])
    .map(([w, n, st]) => `@font-face{font-family:P;font-weight:${w};font-style:${st};src:url("file://${ROOT}/fonts/${dir}/${f.ps}-${n}.ttf")}`).join('');
  const [lw, ln] = f.weights[0];
  const row = (w, s, t) => `<div style="font-weight:${w};font-style:${s}">${t}</div>`;
  return `<!DOCTYPE html><meta charset="utf-8"><style>${faces}
body{margin:0;background:#1e1e2e;color:#cdd6f4;font:26px/1.45 P;font-feature-settings:"calt" 1;padding:16px 20px 40px;width:max-content;min-width:1260px}
div{white-space:pre}</style>
${row(400, 'normal', `${f.name}  \u00b7  ${f.weights.map(w => w[1]).join(' / ')}`)}
${f.weights.map(([w, n], i) => row(w, 'normal', esc(`${n} ${w}   ${f.rows[i]}`))).join('\n')}
<div><span style="font-style:italic">Italic 400  let x = 5;  </span><span style="font-style:italic;font-weight:${lw}">${ln} Italic</span></div>
${row(400, 'normal', ICONS)}
${row(400, 'normal', esc(f.last))}`;
}

(async () => {
  const dirs = process.argv.slice(2).length ? process.argv.slice(2) : Object.keys(FAMILIES);
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'preview-'));
  const b = await chromium.launch();
  const p = await b.newPage({ viewport: { width: 1300, height: 400 }, deviceScaleFactor: 2 });
  for (const d of dirs) {
    const file = path.join(tmp, d + '.html'); fs.writeFileSync(file, html(d, FAMILIES[d]));
    await p.goto('file://' + file); await p.evaluate(() => document.fonts.ready);
    await p.screenshot({ path: path.join(ROOT, 'assets', d + '.png'), fullPage: true });
    console.log('-> assets/' + d + '.png');
  }
  await b.close(); fs.rmSync(tmp, { recursive: true });
})();
