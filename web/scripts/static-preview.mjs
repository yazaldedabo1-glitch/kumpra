// Préversion statique de la vitrine (fichiers HTML + CSS, sans JavaScript ni serveur).
// Lit l'export de `next build` (dossier out/), réécrit les liens en chemins relatifs
// et retire les scripts Next.js : la vitrine est rendue côté serveur, elle reste complète.
import fs from 'node:fs';
import path from 'node:path';

const src = path.resolve('out');
const dest = path.resolve('preview');
fs.rmSync(dest, { recursive: true, force: true });

const files = [];
(function walk(dir) {
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) walk(full);
    else files.push(path.relative(src, full));
  }
})(src);

const keep = (f) => /\.(html|css|svg|png|ico|woff2?)$/.test(f) && !/(^|[\\/])(_not-found|404)([\\/.]|$)/.test(f);
for (const file of files.filter(keep)) {
  // « _ » est réservé par certains hébergeurs : _next/ devient static/.
  const target = path.join(dest, file.replace(/^_next[\\/]/, 'static/'));
  fs.mkdirSync(path.dirname(target), { recursive: true });
  if (!file.endsWith('.html')) { fs.copyFileSync(path.join(src, file), target); continue; }

  const depth = file.split(path.sep).length - 1;
  const up = depth ? '../'.repeat(depth) : './';
  let html = fs.readFileSync(path.join(src, file), 'utf8');
  html = html
    .replace(/<script\b(?![^>]*application\/ld\+json)[^>]*>[\s\S]*?<\/script>/g, '')
    .replace(/<link[^>]+rel="(?:preload|modulepreload)"[^>]*>/g, '')
    // liens internes : /pt/p/x/ -> ../../p/x/index.html
    .replace(/(href|src)="\/(?!\/)([^"#?]*)"/g, (_, attr, p) => {
      let rel = up + p.replace(/^_next\//, 'static/');
      if (attr === 'href' && (p === '' || p.endsWith('/'))) rel += 'index.html';
      return `${attr}="${rel}"`;
    });
  fs.writeFileSync(target, html);
}
fs.writeFileSync(path.join(dest, 'index.html'),
  '<!DOCTYPE html><html lang="pt"><head><meta charset="utf-8"><meta http-equiv="refresh" content="0; url=pt/index.html"><title>Kumpra</title></head><body><a href="pt/index.html">Kumpra</a></body></html>\n');
console.log(`Préversion : ${fs.readdirSync(dest).length} entrées dans ${dest}`);
