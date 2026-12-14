import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { isTheme, themeName, themes, themeBootScript, themeSwatches } from './themes.ts';

test('chaque thème a un nom dans les trois langues et des couleurs dans globals.css', () => {
  const css = readFileSync(new URL('../app/globals.css', import.meta.url), 'utf8');
  for (const id of themes) {
    for (const l of ['pt', 'kea', 'fr']) assert.ok(themeName(id, l).length > 0);
    assert.ok(css.includes(`[data-theme="${id}"]`), id);
    assert.equal(themeSwatches[id].length, 3);
  }
});

test('isTheme refuse les valeurs inconnues', () => {
  assert.equal(isTheme('oceano'), true);
  assert.equal(isTheme('rose'), false);
  assert.equal(isTheme(undefined), false);
});

test('le script de démarrage applique le thème du cookie, sinon le thème classique', () => {
  const run = (cookie: string) => {
    const attrs: Record<string, string> = {};
    const doc = { cookie, documentElement: { setAttribute: (k: string, v: string) => { attrs[k] = v; } }, querySelector: () => null };
    new Function('document', themeBootScript)(doc);
    return attrs['data-theme'];
  };
  assert.equal(run('kumpra_locale=fr; kumpra_theme=noite'), 'noite');
  assert.equal(run('kumpra_theme=inconnu'), 'kumpra');
  assert.equal(run(''), 'kumpra');
});
