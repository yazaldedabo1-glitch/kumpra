// Parcours complet contre le VRAI serveur Laravel (pas la démo) : client → vendeurs → admin → livreur → caisse,
// plus un produit soumis puis validé et une commande Orange Money (pilote simulé).
// Le client et le livreur passent par l'API comme leurs apps ; vendeurs et admin par le site.
// Prérequis : serveur Laravel avec DemoSeeder, SMS_DRIVER=log, ORANGE_MONEY_DRIVER=fake ; site lancé avec API_URL.
// Usage : node scripts/e2e-real.cjs <site> <serveur> <laravel.log> [dossier captures]
const { chromium } = require('playwright');
const assert = require('node:assert/strict');
const fs = require('node:fs');

const [web = 'http://127.0.0.1:3100', server = 'http://127.0.0.1:8000', logFile, shots] = process.argv.slice(2);
assert.ok(logFile, 'chemin du laravel.log requis (codes SMS)');
const api = `${server}/api/v1`;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const shot = async (page, name) => shots && page.screenshot({ path: `${shots}/${name}.png`, fullPage: true });

/** Dernier code SMS envoyé à ce numéro (pilote log). */
async function lastCode(phone) {
  for (let i = 0; i < 20; i++) {
    const lines = fs.readFileSync(logFile, 'utf8').split('\n').filter((l) => l.includes(`[SMS] ${phone}`) && /\b\d{6}\b/.test(l));
    if (lines.length) return lines.at(-1).match(/\b(\d{6})\b/)[1];
    await sleep(250);
  }
  throw new Error(`pas de code pour ${phone}`);
}

async function call(method, path, { token, body, headers = {} } = {}) {
  const res = await fetch(`${api}${path}`, {
    method,
    headers: { Accept: 'application/json', 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}), ...headers },
    body: body ? JSON.stringify(body) : undefined,
  });
  const data = res.status === 204 ? null : await res.json();
  if (!res.ok) throw new Error(`${method} ${path} → ${res.status} ${JSON.stringify(data)}`);
  return data;
}

/** Connexion comme le fait une app : code demandé, lu dans les logs, vérifié. */
async function appLogin(phone) {
  fs.writeFileSync(logFile, '');
  await call('POST', '/auth/otp/request', { body: { phone } });
  const code = await lastCode(phone);
  return (await call('POST', '/auth/otp/verify', { body: { phone, code, device_name: 'e2e' } })).token;
}

/** Un contexte de navigateur par rôle : chacun ne se connecte qu'une fois (un code par minute et par numéro). */
async function webLogin(browser, phone, errors) {
  const page = await (await browser.newContext({ viewport: { width: 1280, height: 860 } })).newPage();
  page.on('pageerror', (e) => errors.push(e.message));
  fs.writeFileSync(logFile, '');
  await page.goto(`${web}/entrar`);
  await page.fill('input[name=phone]', phone.replace('+245', ''));
  await page.click('button');
  await page.waitForSelector('input[name=code]');
  await page.fill('input[name=code]', await lastCode(phone));
  await page.click('button');
  await page.waitForURL(/\/(vendedor|admin)$/);
  return page;
}

async function placeOrder(token, payment_method, variantIds, idem) {
  await call('DELETE', '/cart', { token });
  for (const id of variantIds) await call('POST', '/cart/items', { token, body: { variant_id: id, quantity: 1 } });
  const address = await call('POST', '/addresses', {
    token,
    body: { neighborhood: 'Bairro de Ajuda', landmark: 'Perto da mesquita, portão azul', latitude: 11.8689, longitude: -15.6206, phone: '955123456', whatsapp: '955123456' },
  });
  return (await call('POST', '/orders', { token, body: { address_id: address.data.id, payment_method }, headers: { 'Idempotency-Key': idem } })).data;
}

(async () => {
  const errors = [];
  const browser = await chromium.launch();

  // 1. Client (app) : commande chez deux boutiques, paiement à la livraison
  const products = (await call('GET', '/products?per_page=50')).data;
  const pick = (shop) => products.find((p) => p.shop.name === shop).variants[0];
  const phone = pick('Loja Djassi');
  const dress = pick('Mindjer Moda');
  const customer = await appLogin('+245955123456');
  const order = await placeOrder(customer, 'cash_on_delivery', [phone.id, dress.id], `e2e-${Date.now()}`);
  assert.equal(order.total, phone.price + dress.price + 1500, 'livraison 1 000 + 500 pour la 2e boutique');
  console.log('1. commande', order.reference, order.total);

  // 2. Vendeurs (site) : chacun confirme sa partie
  const sellers = {};
  for (const seller of ['+245955000101', '+245955000102']) {
    const page = (sellers[seller] = await webLogin(browser, seller, errors));
    assert.match(page.url(), /\/vendedor$/, `vendeur ${seller} connecté`);
    await page.goto(`${web}/vendedor/encomendas`);
    await shot(page, `2-vendedor-${seller.slice(-3)}`);
    await page.click(`article:has-text("${order.reference}") button[name=action]`);
    await page.waitForURL(/ok=/);
  }
  assert.equal((await call('GET', `/orders/${order.reference}`, { token: customer })).data.status, 'confirmed');
  console.log('2. confirmée par les deux vendeurs');

  // 3. Admin (site) : course confiée au livreur
  const admin = await webLogin(browser, '+245955000001', errors);
  assert.match(admin.url(), /\/admin$/);
  let page = admin;
  await shot(page, '3-admin');
  await page.goto(`${web}/admin/encomendas?status=confirmed`);
  const card = page.locator(`article:has-text("${order.reference}")`);
  await card.locator('select[name=courier_id]').selectOption({ label: 'Braima Djaló (0)' });
  await card.locator('button:has-text("Atribuir")').click();
  await page.waitForURL(/ok=/);
  console.log('3. confiée à Braima');

  // 4. Livreur (app) : récupère, livre, encaisse
  const courier = await appLogin('+245955000201');
  const [delivery] = (await call('GET', '/courier/deliveries', { token: courier })).data;
  assert.equal(delivery.order_reference, order.reference);
  assert.equal(delivery.cash_to_collect, order.total);
  assert.equal(delivery.pickups.length, 2);
  await call('POST', `/courier/deliveries/${delivery.id}/pickup`, { token: courier });
  await call('POST', `/courier/deliveries/${delivery.id}/deliver`, { token: courier, body: { cash_collected: order.total } });
  assert.equal((await call('GET', '/courier/cash', { token: courier })).cash_in_hand, order.total);
  console.log('4. livrée, cash encaissé');

  // 5. Admin (site) : rapprochement du cash
  await page.goto(`${web}/admin/caixa`);
  await shot(page, '5-caixa');
  await page.click(`tr:has-text("${order.reference}") button`);
  await page.waitForURL(/ok=/);
  assert.equal((await call('GET', '/courier/cash', { token: courier })).cash_in_hand, 0);
  console.log('5. cash rapproché');

  // 6. Vendeur (site) : nouveau produit soumis, puis validé par l'admin et visible dans le catalogue
  page = sellers['+245955000101'];
  await page.goto(`${web}/vendedor/produtos/novo`);
  const name = `Power bank ${Date.now() % 100000}`;
  await page.fill('input[name=name]', name);
  await page.selectOption('select[name=category_id]', { index: 1 });
  await page.locator('input[name=variant_label]').nth(0).fill('Preto');
  await page.locator('input[name=variant_price]').nth(0).fill('8 500');
  await page.locator('input[name=variant_stock]').nth(0).fill('10');
  await page.click('button[value=review]');
  await page.waitForURL(/\/vendedor\/produtos\?ok=/);
  page = admin;
  await page.goto(`${web}/admin/produtos`);
  await page.click(`article:has-text("${name}") button[value=approve]`);
  await page.waitForURL(/ok=/);
  assert.ok((await call('GET', '/products?per_page=50')).data.some((p) => p.name === name), 'produit publié');
  console.log('6. produit soumis et validé');

  // 7. Orange Money (simulé) : commande, page de paiement, payé
  const om = await placeOrder(customer, 'orange_money', [pick('Bonita Beleza').id], `e2e-om-${Date.now()}`);
  assert.equal(om.payment.status, 'pending');
  const pay = await browser.newPage();
  await pay.goto(om.payment.payment_url);
  await shot(pay, '7-orange-money');
  await pay.click('button[value=pay]');
  await pay.waitForSelector('text=Pagamento aceite');
  const paid = (await call('GET', `/orders/${om.reference}`, { token: customer })).data;
  assert.equal(paid.payment.status, 'paid');
  console.log('7. Orange Money payé', om.reference);

  assert.deepEqual(errors, []);
  await browser.close();
  console.log('OK : chaîne complète contre le vrai serveur');
})().catch((e) => { console.error(e); process.exit(1); });
