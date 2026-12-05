// Parcours de bout en bout de l'espace vendeur et de l'admin, en mode démonstration.
// Usage : DEMO_MODE=1 npx next start -p 3100 & node scripts/e2e-backoffice.cjs http://127.0.0.1:3100
const { chromium } = require('playwright');
const assert = require('node:assert/strict');

const base = process.argv[2] ?? 'http://127.0.0.1:3100';
const shots = process.argv[3];

async function login(page, phone) {
  await page.goto(`${base}/entrar`);
  await page.fill('input[name=phone]', phone);
  await page.click('button');
  await page.fill('input[name=code]', '123456');
  await page.click('button');
  await page.waitForLoadState('networkidle');
}
const shot = async (page, name) => shots && page.screenshot({ path: `${shots}/${name}.png`, fullPage: true });

(async () => {
  const browser = await chromium.launch();
  const errors = [];
  const ctx = await browser.newContext({ viewport: { width: 1280, height: 860 } });
  const page = await ctx.newPage();
  page.on('pageerror', (e) => errors.push(e.message));

  // vendeur : connexion, commande à confirmer, nouveau produit
  await login(page, '955 000 101');
  assert.match(page.url(), /\/vendedor$/);
  assert.ok(await page.isVisible('text=Loja Djassi'));
  await shot(page, '1-vendedor');

  await page.goto(`${base}/vendedor/encomendas`);
  await shot(page, '2-encomendas');
  await page.click('article:has-text("KP-7F3K9Q") button:has-text("Confirmar")');
  await page.waitForURL(/ok=/);
  assert.ok(await page.isVisible('article:has-text("KP-7F3K9Q") >> text=Confirmada'), 'commande confirmée (les deux vendeurs ont accepté)');

  await page.goto(`${base}/vendedor/produtos/novo`);
  await page.fill('input[name=name]', 'Power bank 10000 mAh');
  await page.selectOption('select[name=category_id]', '1');
  const labels = page.locator('input[name=variant_label]');
  const prices = page.locator('input[name=variant_price]');
  const stocks = page.locator('input[name=variant_stock]');
  await labels.nth(0).fill('Preto'); await prices.nth(0).fill('8 500'); await stocks.nth(0).fill('10');
  await labels.nth(1).fill('Branco'); await prices.nth(1).fill('8500'); await stocks.nth(1).fill('3');
  await shot(page, '3-novo-produto');
  await page.click('button[value=review]');
  await page.waitForURL(/\/vendedor\/produtos\?ok=/);
  assert.ok(await page.isVisible('tr:has-text("Power bank 10000 mAh") >> text=Em verificação'));
  await shot(page, '4-produtos');

  await page.goto(`${base}/vendedor/receitas`);
  await shot(page, '5-receitas');

  // langue
  await page.click('button[value=fr]');
  await page.waitForLoadState('networkidle');
  assert.ok(await page.isVisible('h1:has-text("Revenus")'));
  await page.click('button[value=pt]');

  // admin : boutiques, produits, livreur, caisse
  await page.click('text=Sair');
  await page.waitForURL(/\/entrar/);
  await login(page, '955000001');
  assert.match(page.url(), /\/admin$/);
  await shot(page, '6-admin');

  await page.goto(`${base}/admin/lojas`);
  await shot(page, '7-lojas');
  await page.click('article:has-text("Beleza Natural Cuntum") button[value=approve]');
  await page.waitForURL(/ok=/);
  assert.ok(!(await page.isVisible('text=Beleza Natural Cuntum')), 'boutique validée, plus dans « en vérification »');
  await page.fill('article:has-text("Eletro Bairro Militar") input[name=reason]', 'Fotos da loja em falta');
  await page.click('article:has-text("Eletro Bairro Militar") button[value=reject]');
  await page.waitForURL(/ok=/);

  await page.goto(`${base}/admin/produtos`);
  await page.click('article:has-text("Power bank") button[value=approve]');
  await page.waitForURL(/ok=/);
  assert.ok(!(await page.isVisible('article:has-text("Power bank")')));

  await page.goto(`${base}/admin/encomendas?status=confirmed`);
  await shot(page, '8-encomendas-admin');
  await page.selectOption('article:has-text("KP-7F3K9Q") select[name=courier_id]', { label: 'Tcherno Baldé (1)' });
  await page.click('article:has-text("KP-7F3K9Q") button:has-text("Atribuir")');
  await page.waitForURL(/ok=/);
  assert.ok(!(await page.isVisible('article:has-text("KP-7F3K9Q")')), 'commande affectée, plus dans « confirmées »');

  await page.goto(`${base}/admin/caixa`);
  await shot(page, '9-caixa');
  assert.ok(await page.isVisible('text=−0') === false);
  await page.click('tr:has-text("KP-B3N6XD") button');
  await page.waitForURL(/ok=/);
  assert.ok(!(await page.isVisible('tr:has-text("KP-B3N6XD")')));

  // un vendeur ne peut pas ouvrir l'admin
  await page.click('text=Sair');
  await login(page, '955000101');
  await page.goto(`${base}/admin`);
  assert.match(page.url(), /\/entrar\?erro=role/);

  // mobile
  const m = await browser.newPage({ viewport: { width: 390, height: 844 } });
  await m.context().addCookies(await ctx.cookies());
  await m.goto(`${base}/vendedor/encomendas`);
  if (shots) await m.screenshot({ path: `${shots}/10-mobile.png` });

  assert.deepEqual(errors, []);
  await browser.close();
  console.log('OK : parcours vendeur et admin');
})().catch((e) => { console.error(e); process.exit(1); });
