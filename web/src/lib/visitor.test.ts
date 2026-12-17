import { test } from 'node:test';
import assert from 'node:assert/strict';
import { isVisitorId, readConsent, readCookie } from './visitor.ts';

test('lit un cookie parmi d’autres', () => {
  assert.equal(readCookie('kumpra_theme=caju; kumpra_vid=abc-123', 'kumpra_vid'), 'abc-123');
  assert.equal(readCookie('', 'kumpra_vid'), null);
  assert.equal(readCookie(undefined, 'kumpra_vid'), null);
});

test('le consentement ne vaut que oui ou non', () => {
  assert.equal(readConsent('kumpra_consent=yes'), 'yes');
  assert.equal(readConsent('kumpra_consent=no'), 'no');
  assert.equal(readConsent('kumpra_consent=peut-etre'), null);
  assert.equal(readConsent('autre=1'), null);
});

test('identifiant de visiteur au format attendu par l’API', () => {
  assert.ok(isVisitorId('6f1c2a9e-0b7d-4a51-9c3e-2d8f4b6a1e90'));
  assert.ok(!isVisitorId('court'));
  assert.ok(!isVisitorId('a'.repeat(37)));
  assert.ok(!isVisitorId('6f1c2a9e;drop'));
  assert.ok(!isVisitorId(null));
});
