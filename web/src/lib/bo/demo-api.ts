// Fausse API en mémoire, utilisée quand API_URL est vide (démonstration et préversion).
// Elle imite les routes et les formes de réponse de l'API Laravel /api/v1.
import type { AdminCategory, Banner, AdminOrder, AdminReview, Dashboard, Payout, PayoutBalance, ApiVariant, CashDay, CashDelivery, Courier, CourierDetail, DeliveryStatus, DeliveryZone, OrderStatus, SellerOrder, SellerProduct, Shop, SellerAgreement, SellerContract, ShopIdentity, User } from './types.ts';

export class DemoApiError extends Error {
  constructor(public status: number, message: string, public errors: Record<string, string[]> = {}) { super(message); }
}

const now = () => new Date().toISOString();
/** Mots de passe changés pendant la démonstration (sinon kumpra123). */
const demoPasswords = new Map<number, string>();
const daysAgo = (d: number) => new Date(Date.now() - d * 86_400_000).toISOString();

const categories = [
  { id: 1, slug: 'telemoveis', name: 'Telemóveis' },
  { id: 2, slug: 'moda', name: 'Moda' },
  { id: 3, slug: 'cosmeticos', name: 'Beleza' },
  { id: 4, slug: 'eletrodomesticos', name: 'Casa' },
];

/** Catégories gérées par l'admin (deux niveaux), en mémoire pour la démonstration. */
const adminCategories: AdminCategory[] = [
  { id: 1, parent_id: null, slug: 'telemoveis', name: 'Telemóveis', names: { pt: 'Telemóveis', kea: 'Telefoni', fr: 'Téléphones' }, icon: 'phone', position: 0, is_active: true },
  { id: 2, parent_id: null, slug: 'moda', name: 'Moda', names: { pt: 'Moda', kea: 'Ropa', fr: 'Mode' }, icon: 'moda', position: 1, is_active: true },
  { id: 3, parent_id: null, slug: 'cosmeticos', name: 'Beleza', names: { pt: 'Beleza', kea: 'Beleza', fr: 'Beauté' }, icon: 'beleza', position: 2, is_active: true },
  { id: 4, parent_id: null, slug: 'eletrodomesticos', name: 'Casa', names: { pt: 'Casa', kea: 'Kasa', fr: 'Maison' }, icon: 'casa', position: 3, is_active: true },
  { id: 11, parent_id: 1, slug: 'telemoveis-smartphones', name: 'Smartphones', names: { pt: 'Smartphones' }, icon: null, position: 0, is_active: true },
  { id: 12, parent_id: 1, slug: 'telemoveis-acessorios', name: 'Acessórios', names: { pt: 'Acessórios', kea: 'Akisoriu', fr: 'Accessoires' }, icon: null, position: 1, is_active: true },
  { id: 21, parent_id: 2, slug: 'moda-mulher', name: 'Mulher', names: { pt: 'Mulher', kea: 'Mindjer', fr: 'Femme' }, icon: null, position: 0, is_active: true },
  { id: 22, parent_id: 2, slug: 'moda-homem', name: 'Homem', names: { pt: 'Homem', kea: 'Omi', fr: 'Homme' }, icon: null, position: 1, is_active: true },
];
const slugify = (t: string) => t.normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '') || 'categoria';
const catOrder = (a: AdminCategory, b: AdminCategory) => a.position - b.position || a.id - b.id;

const users: User[] = [
  { id: 1, phone: '+245955000001', name: 'Admin Kumpra', role: 'admin', locale: 'pt', is_owner: true, is_active: true },
  { id: 2, phone: '+245955000101', name: 'Djassi Mendes', role: 'seller', locale: 'pt' },
  { id: 3, phone: '+245955000202', name: 'Aminata Sanhá', role: 'customer', locale: 'pt' },
  { id: 4, phone: '+245955000303', name: 'Braima Djaló', role: 'customer', locale: 'kea' },
  { id: 5, phone: '+245966000401', name: 'Tcherno Baldé', role: 'courier', locale: 'pt' },
  { id: 6, phone: '+245966000402', name: 'Fodé Camará', role: 'courier', locale: 'pt' },
];

const shops: Shop[] = [
  { id: 1, name: 'Loja Djassi', slug: 'loja-djassi', description: 'Telemóveis e acessórios com garantia.', phone: '+245955000101', whatsapp: '+245955000101', neighborhood: 'Bandim', status: 'verified', status_reason: null, verified_at: daysAgo(40), created_at: daysAgo(45) },
  { id: 2, name: 'Mindjer Moda', slug: 'mindjer-moda', description: 'Pano di pinti e roupa wax.', phone: '+245955000102', whatsapp: null, neighborhood: 'Pluba', status: 'verified', status_reason: null, verified_at: daysAgo(30), created_at: daysAgo(31) },
  { id: 3, name: 'Beleza Natural Cuntum', slug: 'beleza-natural-cuntum', description: 'Karité e óleos naturais.', phone: '+245955000303', whatsapp: '+245955000303', neighborhood: 'Cuntum', status: 'pending', status_reason: null, verified_at: null, created_at: daysAgo(1) },
  { id: 4, name: 'Eletro Bairro Militar', slug: 'eletro-bairro-militar', description: 'Ventoinhas, panelas, pequenos eletrodomésticos.', phone: '+245955000202', whatsapp: null, neighborhood: 'Bairro Militar', status: 'pending', status_reason: null, verified_at: null, created_at: daysAgo(2) },
];
const shopOwner: Record<number, number> = { 1: 2, 2: 7, 3: 4, 4: 3 };

/** Dossiers d'identité de démonstration (les fichiers ne sont pas gardés). */
const emptyIdentity = (): ShopIdentity => ({ document_type: null, document_number: null, has_front: false, has_back: false, has_selfie: false, complete: false, missing: ['document_type', 'front', 'back', 'selfie'], submitted_at: null, updated_at: null });
const identities: Record<number, ShopIdentity> = {
  3: { document_type: 'national_id', document_number: 'GB-1234567', has_front: true, has_back: true, has_selfie: true, complete: true, missing: [], submitted_at: daysAgo(1), updated_at: daysAgo(1) },
};
function refreshIdentity(id: ShopIdentity): ShopIdentity {
  id.missing = [
    ...(id.document_type ? [] : ['document_type' as const]),
    ...(id.has_front ? [] : ['front' as const]),
    ...(id.document_type !== 'passport' && !id.has_back ? ['back' as const] : []),
    ...(id.has_selfie ? [] : ['selfie' as const]),
  ];
  id.complete = id.missing.length === 0;
  id.submitted_at = id.complete ? now() : null;
  id.updated_at = now();
  return id;
}
/** Contrats vendeur acceptés (démonstration). */
const CONTRACT_VERSION = '2026-12';
const agreements: Record<number, SellerAgreement> = {
  3: { version: CONTRACT_VERSION, current: true, locale: 'kea', signer_name: 'Fatumata Baldé', phone: '+245955000103', accepted_at: daysAgo(1), ip: '41.79.0.12', channel: 'app-vendeur', body_sha256: 'demo' },
};
const demoContractTexts: SellerContract['texts'] = {
  pt: { title: 'Contrato de vendedor e política de utilização da Kumpra (demonstração)', body: '## 1. Inscrição e verificação\n- O Vendedor dá informações verdadeiras e envia um documento de identidade e um selfie em vídeo.\n\n## 2. Pagamento e comissão\n- O cliente paga à Kumpra. A Kumpra paga ao Vendedor o preço de venda menos uma comissão de 10 %.' },
  kea: { title: 'Kontratu di bindidur ku regra di uzu di Kumpra (demonstrason)', body: '## 1. Inskrison ku verifikason\n- Bindidur ta da informason di bardadi i i ta manda dukumentu di identidadi ku selfie na vídeu.\n\n## 2. Pagamentu ku komison\n- Klienti ta paga Kumpra. Kumpra ta paga Bindidur presu di bindi menus un komison di 10 %.' },
  fr: { title: 'Contrat vendeur et politique d’utilisation de Kumpra (démonstration)', body: '## 1. Inscription et vérification\n- Le Vendeur donne des informations exactes et envoie une pièce d’identité et un selfie vidéo.\n\n## 2. Paiement et commission\n- Le client paie Kumpra. Kumpra reverse au Vendeur le prix de vente moins une commission de 10 %.' },
};
const withIdentity = (s: Shop): Shop => ({ ...s, identity: identities[s.id] ?? emptyIdentity(), contract: agreements[s.id] ?? null });

let nextId = 100;
const v = (attributes: Record<string, string> | null, price: number, stock: number, compare: number | null = null): ApiVariant =>
  ({ id: nextId++, sku: null, attributes, price, compare_at_price: compare, stock });

const products: (SellerProduct & { shop_id: number })[] = [
  { id: 1, shop_id: 1, slug: 'samsung-galaxy-a15', name: 'Samsung Galaxy A15 · 128 GB', description: 'Ecrã 6,5", bateria 5000 mAh.', status: 'active', status_reason: null, price_from: 95000, in_stock: true, category: categories[0], images: [], variants: [v({ cor: 'Preto' }, 95000, 4), v({ cor: 'Azul' }, 95000, 2), v({ cor: 'Verde' }, 97000, 0)] },
  { id: 2, shop_id: 1, slug: 'tecno-spark-20', name: 'Tecno Spark 20', description: '128 GB, câmara 50 MP.', status: 'active', status_reason: null, price_from: 72000, in_stock: true, category: categories[0], images: [], variants: [v({ cor: 'Preto' }, 72000, 6, 80000)] },
  { id: 3, shop_id: 1, slug: 'capa-silicone', name: 'Capa silicone + película', description: 'Para Samsung A15 e Tecno Spark 20.', status: 'active', status_reason: null, price_from: 2500, in_stock: true, category: categories[0], images: [], variants: [v({ modelo: 'A15' }, 2500, 20), v({ modelo: 'Spark 20' }, 2500, 15)] },
  { id: 4, shop_id: 1, slug: 'carregador-rapido', name: 'Carregador rápido 25 W', description: 'USB-C, com cabo.', status: 'pending_review', status_reason: null, price_from: 6000, in_stock: true, category: categories[0], images: [], variants: [v(null, 6000, 12)] },
  { id: 5, shop_id: 1, slug: 'auriculares', name: 'Auriculares Bluetooth', description: '', status: 'draft', status_reason: null, price_from: 9000, in_stock: true, category: categories[0], images: [], variants: [v(null, 9000, 5)] },
  { id: 6, shop_id: 2, slug: 'vestido-pano-di-pinti', name: 'Vestido pano di pinti', description: 'Tecido tradicional.', status: 'pending_review', status_reason: null, price_from: 12500, in_stock: true, category: categories[1], images: [], variants: [v({ tamanho: 'S' }, 12500, 3), v({ tamanho: 'M' }, 12500, 5)] },
];

const item = (id: number, name: string, attrs: Record<string, string> | null, price: number, qty: number, status: SellerOrder['items'][number]['status']) =>
  ({ id, product_name: name, variant_attributes: attrs, attributes: attrs, unit_price: price, quantity: qty, line_total: price * qty, status });

interface DemoOrder {
  reference: string; status: OrderStatus; customer_id: number; neighborhood: string; landmark: string; phone: string;
  items: (ReturnType<typeof item> & { shop_id: number })[]; delivery_fee: number; created_at: string;
  delivery: { id: number; status: DeliveryStatus; courier_id: number | null; cash_collected: number | null; delivered_at: string | null; reconciled: boolean } | null;
  cancellation_reason: string | null;
  eta?: { from: string; to: string };
}

/** Délais par quartier, comme la migration de l'API. */
const zones: DeliveryZone[] = ([
  ['Bissau Velho', 45, 120, 15], ['Bandim', 60, 120, 20], ['Pluba', 60, 150, 25], ['Cuntum', 60, 150, 25], ['Bairro Militar', 60, 150, 25],
  ['Bairro de Ajuda', 60, 150, 25], ['Missirá', 60, 150, 20], ['Reno', 90, 180, 30], ['Plack', 90, 180, 30], ['Antula', 90, 180, 35],
] as const).map(([neighborhood, min, max, ride], i) => ({ id: i + 1, neighborhood, min_minutes: min, max_minutes: max, ride_minutes: ride, position: i + 1, is_active: true }));
const defaultEstimate = { min: 60, max: 180, ride: 30 };
const inMinutes = (from: string, m: number) => new Date(new Date(from).getTime() + m * 60_000).toISOString();

const orders: DemoOrder[] = [
  { reference: 'KP-7F3K9Q', status: 'pending', customer_id: 3, neighborhood: 'Bairro Militar', landmark: 'Atrás da escola, casa amarela', phone: '+245955000202', delivery_fee: 1500, created_at: daysAgo(0),
    items: [{ ...item(1, 'Samsung Galaxy A15 · 128 GB', { cor: 'Preto' }, 95000, 1, 'pending'), shop_id: 1 }, { ...item(2, 'Vestido pano di pinti', { tamanho: 'M' }, 12500, 1, 'confirmed'), shop_id: 2 }],
    delivery: { id: 11, status: 'pending', courier_id: null, cash_collected: null, delivered_at: null, reconciled: false }, cancellation_reason: null },
  { reference: 'KP-H8M2RT', status: 'confirmed', customer_id: 4, neighborhood: 'Missirá', landmark: 'Perto da mesquita, portão azul', phone: '+245955000303', delivery_fee: 1000, created_at: daysAgo(1),
    items: [{ ...item(3, 'Capa silicone + película', { modelo: 'A15' }, 2500, 2, 'ready'), shop_id: 1 }],
    delivery: { id: 12, status: 'pending', courier_id: null, cash_collected: null, delivered_at: null, reconciled: false }, cancellation_reason: null },
  { reference: 'KP-Q5WZ7C', status: 'out_for_delivery', customer_id: 3, neighborhood: 'Bairro Militar', landmark: 'Atrás da escola, casa amarela', phone: '+245955000202', delivery_fee: 1000, created_at: daysAgo(2),
    items: [{ ...item(4, 'Tecno Spark 20', { cor: 'Preto' }, 72000, 1, 'ready'), shop_id: 1 }],
    delivery: { id: 13, status: 'picked_up', courier_id: 5, cash_collected: null, delivered_at: null, reconciled: false }, cancellation_reason: null },
  { reference: 'KP-B3N6XD', status: 'delivered', customer_id: 4, neighborhood: 'Missirá', landmark: 'Perto da mesquita, portão azul', phone: '+245955000303', delivery_fee: 1000, created_at: daysAgo(4),
    items: [{ ...item(5, 'Samsung Galaxy A15 · 128 GB', { cor: 'Azul' }, 95000, 1, 'delivered'), shop_id: 1 }],
    delivery: { id: 14, status: 'delivered', courier_id: 5, cash_collected: 96000, delivered_at: daysAgo(3), reconciled: false }, cancellation_reason: null },
  { reference: 'KP-T9L4GA', status: 'delivered', customer_id: 3, neighborhood: 'Bairro Militar', landmark: 'Atrás da escola, casa amarela', phone: '+245955000202', delivery_fee: 1500, created_at: daysAgo(6),
    items: [{ ...item(6, 'Capa silicone + película', { modelo: 'Spark 20' }, 2500, 1, 'delivered'), shop_id: 1 }, { ...item(7, 'Vestido pano di pinti', { tamanho: 'S' }, 12500, 1, 'delivered'), shop_id: 2 }],
    delivery: { id: 15, status: 'delivered', courier_id: 6, cash_collected: 15000, delivered_at: daysAgo(5), reconciled: false }, cancellation_reason: null },
];

const banners: Banner[] = [
  { id: 1, title: 'Telemóveis em promoção', subtitle: 'Smartphones com garantia, entrega em Bissau', cta: 'Ver ofertas', color: '#0F6B4F', image_url: null, link_type: 'category', link_value: 'telemoveis', position: 0, is_active: true, starts_at: null, ends_at: null },
  { id: 2, title: 'Moda feita em Bissau', subtitle: 'Pano di pinti e wax', cta: 'Descobrir', color: '#B5179E', image_url: null, link_type: 'category', link_value: 'moda', position: 1, is_active: true, starts_at: null, ends_at: null },
  { id: 3, title: 'Pague na entrega', subtitle: 'Em dinheiro ou Orange Money', cta: null, color: '#E85D04', image_url: null, link_type: 'none', link_value: null, position: 2, is_active: false, starts_at: null, ends_at: null },
];

function bannerFromBody(body: Record<string, unknown>, base: Banner): Banner {
  const text = (k: string) => (k in body ? (String(body[k] ?? '').trim() || null) : (base as unknown as Record<string, string | null>)[k]);
  const title = text('title') ?? '';
  if (title.length < 2) fail(422, 'O título é obrigatório.', 'title');
  const linkType = (text('link_type') ?? 'none') as Banner['link_type'];
  if (linkType !== 'none' && !text('link_value')) fail(422, 'Indique para onde leva a promoção.', 'link_value');
  return { ...base, title, subtitle: text('subtitle'), cta: text('cta'), color: text('color') ?? base.color, link_type: linkType, link_value: linkType === 'none' ? null : text('link_value'),
    position: 'position' in body ? Number(body.position) || 0 : base.position, is_active: 'is_active' in body ? body.is_active === '1' || body.is_active === true : base.is_active,
    starts_at: text('starts_at'), ends_at: text('ends_at'), image_url: body.remove_image ? null : body.image ? '/icon.png' : base.image_url };
}

const COMMISSION = 0.1; // provisoire, comme DEFAULT_COMMISSION_BPS=1000
// partagé entre les pages et les routes (export CSV), que Next.js charge comme modules séparés
const sessions: Map<string, number> = ((globalThis as { __kumpraDemoSessions?: Map<string, number> }).__kumpraDemoSessions ??= new Map());
const reviews: AdminReview[] = [
  { id: 1, rating: 5, comment: 'Creme muito bom, cheira bem. Chegou no dia seguinte.', status: 'published', verified_purchase: true, author: { id: 50, name: 'Fatumata Cassamá', phone: '+245955300001' }, product: { id: 7, slug: 'creme-karite', name: 'Creme corporal karité' }, created_at: daysAgo(8) },
  { id: 2, rating: 4, comment: 'Bom produto, embalagem simples.', status: 'published', verified_purchase: true, author: { id: 51, name: 'Mamadu Sanhá', phone: '+245955300002' }, product: { id: 7, slug: 'creme-karite', name: 'Creme corporal karité' }, created_at: daysAgo(16) },
  { id: 3, rating: 1, comment: 'Vendedor ladrão!!! Nunca mais.', status: 'published', verified_purchase: true, author: { id: 52, name: 'Cliente zangado', phone: '+245955300003' }, product: { id: 2, slug: 'tecno-spark-20', name: 'Tecno Spark 20' }, created_at: daysAgo(1) },
];

function sellerOrder(o: DemoOrder, shopId: number): SellerOrder {
  const items = o.items.filter((i) => i.shop_id === shopId).map(({ shop_id: _s, attributes: _a, ...rest }) => rest);
  const total = items.reduce((s, i) => s + i.line_total, 0);
  const commission = Math.round(total * COMMISSION);
  return { reference: o.reference, status: o.status, payment_method: 'cash_on_delivery', delivery_neighborhood: o.neighborhood, items, shop_total: total, commission, net: total - commission, created_at: o.created_at };
}

function adminOrder(o: DemoOrder): AdminOrder {
  const byShop = new Map<number, DemoOrder['items']>();
  for (const i of o.items) byShop.set(i.shop_id, [...(byShop.get(i.shop_id) ?? []), i]);
  const subtotal = o.items.reduce((s, i) => s + i.line_total, 0);
  const customer = users.find((u) => u.id === o.customer_id);
  const courier = users.find((u) => u.id === o.delivery?.courier_id);
  return {
    reference: o.reference, status: o.status, payment_method: 'cash_on_delivery', subtotal, delivery_fee: o.delivery_fee, total: subtotal + o.delivery_fee,
    delivery_address: { neighborhood: o.neighborhood, landmark: o.landmark, phone: o.phone },
    customer: { name: customer?.name ?? null, phone: o.phone },
    shops: [...byShop].map(([id, items]) => ({ shop: { id, name: shops.find((s) => s.id === id)?.name }, items: items.map(({ shop_id: _s, ...rest }) => rest) })),
    delivery: o.delivery ? { status: o.delivery.status, cash_to_collect: subtotal + o.delivery_fee, delivered_at: o.delivery.delivered_at, courier: courier ? { id: courier.id, name: courier.name } : null } : undefined,
    cancellation_reason: o.cancellation_reason, created_at: o.created_at,
    ...(['pending', 'confirmed', 'preparing', 'out_for_delivery'].includes(o.status) ? { eta: o.eta ?? defaultEta(o) } : {}),
  };
}

function zoneTimes(body: Record<string, unknown>, floor = 10) {
  const min = Number(body.min_minutes), max = Number(body.max_minutes);
  if (!(min >= floor && min <= 2880)) throw new DemoApiError(422, 'Mínimo inválido.', { min_minutes: ['Mínimo inválido.'] });
  if (!(max >= min && max <= 2880)) throw new DemoApiError(422, 'O máximo deve ser maior ou igual ao mínimo.', { max_minutes: ['O máximo deve ser maior ou igual ao mínimo.'] });
  return { min_minutes: min, max_minutes: max };
}

function defaultEta(o: DemoOrder) {
  const z = zones.find((x) => x.neighborhood === o.neighborhood);
  return { from: inMinutes(o.created_at, z?.min_minutes ?? defaultEstimate.min), to: inMinutes(o.created_at, z?.max_minutes ?? defaultEstimate.max) };
}

/** Même calcul que l'API (Admin\\DashboardController), sur les commandes de démonstration ; Bissau = UTC. */
function demoDashboard(date: string | null, fromParam: string | null = null, toParam: string | null = null): Dashboard {
  const today = new Date().toISOString().slice(0, 10);
  const [from, to] = fromParam && toParam ? [fromParam, toParam] : [date ?? today, date ?? today];
  const day = to;
  const inRange = (iso: string | null) => !!iso && iso.slice(0, 10) >= from && iso.slice(0, 10) <= to;
  const kept = orders.filter((o) => o.status !== 'cancelled');
  const sub = (o: DemoOrder) => o.items.filter((i) => i.status !== 'cancelled').reduce((s, i) => s + i.line_total, 0);
  const placed = orders.filter((o) => inRange(o.created_at));
  const keptToday = placed.filter((o) => o.status !== 'cancelled');
  const deliveredToday = orders.filter((o) => o.delivery?.status === 'delivered' && inRange(o.delivery.delivered_at));
  const minutes = (iso: string) => Math.floor((Date.now() - Date.parse(iso)) / 60_000);
  const late: Dashboard['late'] = [];
  for (const o of orders) {
    const reason = o.status === 'pending' ? 'seller' : o.status === 'confirmed' ? 'assign' : o.delivery?.status === 'picked_up' ? 'delivery' : null;
    const limit = { seller: 120, assign: 60, delivery: 180 };
    if (reason && minutes(o.created_at) >= limit[reason]) {
      late.push({ order_id: 0, reference: o.reference, status: o.status, total: sub(o) + o.delivery_fee, reason, since: o.created_at, minutes: minutes(o.created_at) });
    }
  }
  // graphique : 7 derniers jours pour un jour, chaque jour jusqu'à 62 jours, chaque mois au-delà
  const DAY = 86_400_000;
  const start = from === to ? Date.parse(`${to}T00:00:00Z`) - 6 * DAY : Date.parse(`${from}T00:00:00Z`);
  const end = Date.parse(`${to}T00:00:00Z`);
  const unit: Dashboard['series_unit'] = (end - start) / DAY > 61 ? 'month' : 'day';
  const keys: string[] = [];
  for (let t = start; t <= end; t += DAY) {
    const k = new Date(t).toISOString().slice(0, unit === 'month' ? 7 : 10);
    if (keys.at(-1) !== k) keys.push(k);
  }
  const week = keys.map((k) => {
    const list = kept.filter((o) => o.created_at.startsWith(k) && o.created_at.slice(0, 10) >= new Date(start).toISOString().slice(0, 10) && o.created_at.slice(0, 10) <= to);
    return { date: k, orders: list.length, sales: list.reduce((s, o) => s + sub(o), 0) };
  });
  return {
    date: day,
    from,
    to,
    series_unit: unit,
    today: {
      orders: placed.length, cancelled: placed.length - keptToday.length,
      sales: keptToday.reduce((s, o) => s + sub(o), 0), delivery_fees: keptToday.reduce((s, o) => s + o.delivery_fee, 0),
      commission: Math.round(keptToday.reduce((s, o) => s + sub(o), 0) * COMMISSION),
      delivered: deliveredToday.length, failed: 0,
      cash_collected: deliveredToday.reduce((s, o) => s + (o.delivery!.cash_collected ?? 0), 0),
    },
    now: {
      waiting_seller: orders.filter((o) => o.status === 'pending').length,
      to_assign: orders.filter((o) => o.status === 'confirmed').length,
      on_the_way: orders.filter((o) => ['assigned', 'picked_up'].includes(o.delivery?.status ?? '')).length,
      cash_in_hand: orders.filter((o) => o.delivery?.status === 'delivered' && !o.delivery.reconciled).reduce((s, o) => s + (o.delivery!.cash_collected ?? 0), 0),
      pending_shops: shops.filter((x) => x.status === 'pending').length,
      pending_products: products.filter((p) => p.status === 'pending_review').length,
      low_reviews: reviews.filter((r) => r.status === 'published' && r.rating <= 2 && Date.now() - Date.parse(r.created_at) < 7 * 86_400_000).length,
    },
    late: late.sort((a, b) => b.minutes - a.minutes).slice(0, 10),
    week,
  };
}

// Reversements de démonstration : un déjà payé à Loja Djassi le mois dernier.
const payouts: (Payout & { shop_id: number; items: string[] })[] = [
  { id: 1, shop_id: 1, items: [], shop: { id: 1, name: 'Loja Djassi', phone: '+245955000101' }, period_start: daysAgo(40).slice(0, 10), period_end: daysAgo(33).slice(0, 10),
    gross_amount: 190000, commission_amount: 19000, net_amount: 171000, status: 'paid', method: 'orange_money', reference: 'OM-48213', paid_at: daysAgo(30), items_count: 2, created_at: daysAgo(31) },
];
const paidKey = (o: DemoOrder, shopId: number) => `${o.reference}:${shopId}`;

/** Même règle que l'API : dû quand livré, pas encore reversé, et argent reçu (ici : numerário entregue). */
function demoBalances(onlyShop?: number): PayoutBalance[] {
  const taken = new Set(payouts.flatMap((p) => p.items));
  const rows = new Map<number, PayoutBalance>();
  for (const o of orders.filter((x) => x.delivery?.status === 'delivered')) {
    for (const shopId of new Set(o.items.map((i) => i.shop_id))) {
      if (taken.has(paidKey(o, shopId)) || (onlyShop && shopId !== onlyShop)) continue;
      const shop = shops.find((s) => s.id === shopId)!;
      const row = rows.get(shopId) ?? { shop: { id: shop.id, name: shop.name, phone: shop.phone, whatsapp: shop.whatsapp }, items: 0, gross: 0, commission: 0, net: 0, awaiting_cash: 0 };
      const lines = o.items.filter((i) => i.shop_id === shopId);
      const gross = lines.reduce((s, i) => s + i.line_total, 0);
      const commission = Math.round(gross * COMMISSION);
      if (o.delivery!.reconciled) {
        row.items += lines.length; row.gross += gross; row.commission += commission; row.net += gross - commission;
      } else {
        row.awaiting_cash += gross - commission;
      }
      rows.set(shopId, row);
    }
  }
  return [...rows.values()].sort((a, b) => b.net - a.net);
}

const findOrder = (ref: string) => orders.find((o) => o.reference === ref) ?? fail(404, 'Encomenda não encontrada.');
function fail(status: number, message: string, field?: string): never {
  throw new DemoApiError(status, message, field ? { [field]: [message] } : {});
}
// démo : nombre de clients qui ont chaque produit en favori
const favoriteCounts: Record<number, number> = { 1: 14, 2: 9, 3: 4, 6: 6 };
const withFavs = (p: SellerProduct) => ({ ...p, favorites_count: favoriteCounts[p.id] ?? 0 });
const page = <T>(data: T[]) => ({ data, meta: { current_page: 1, last_page: 1, total: data.length } });

function productFromBody(body: Record<string, unknown>, base: Partial<SellerProduct & { shop_id: number }>) {
  const variants = ((body.variants as ApiVariant[] | undefined) ?? base.variants ?? []).map((x) => ({ ...x, id: x.id ?? nextId++ }));
  const categoryId = Number(body.category_id ?? base.category?.id);
  const sub = adminCategories.find((c) => c.id === categoryId);
  const category = categories.find((c) => c.id === categoryId) ?? (sub ? { id: sub.id, slug: sub.slug, name: sub.name } : null);
  return {
    ...base,
    name: String(body.name ?? base.name ?? ''),
    description: (body.description as string | undefined) ?? base.description ?? null,
    category, variants,
    price_from: variants.length ? Math.min(...variants.map((x) => x.price)) : null,
    in_stock: variants.some((x) => x.stock > 0),
    status: body.draft ? 'draft' : 'pending_review',
    status_reason: null,
  } as SellerProduct & { shop_id: number };
}

/** Exécute une requête sur la fausse API et renvoie le corps JSON (ou null pour 204). */
export function demoCall(method: string, path: string, body: Record<string, unknown> = {}, token?: string): unknown {
  const [route, query = ''] = path.split('?');
  const params = new URLSearchParams(query);
  const user = token ? users.find((u) => u.id === sessions.get(token)) : undefined;
  const need = (...roles: string[]) => {
    if (!user) fail(401, 'Unauthenticated.');
    if (roles.length && !roles.includes(user.role)) fail(403, 'Acesso reservado.');
    return user;
  };
  const myShop = () => {
    const u = need();
    const id = Object.entries(shopOwner).find(([, owner]) => owner === u.id)?.[0];
    return shops.find((s) => s.id === Number(id)) ?? fail(404, 'Ainda não tem loja.');
  };
  const m = (re: RegExp) => route.match(re);
  let r: RegExpMatchArray | null;

  // --- connexion ---
  if (method === 'POST' && route === '/auth/otp/request') {
    const phone = String(body.phone ?? '').replace(/\D/g, '').slice(-9);
    if (!/^9\d{8}$/.test(phone)) fail(422, 'Número de telemóvel inválido.', 'phone');
    return { message: 'Código de demonstração: 123456', phone: `+245${phone}`, channel: 'sms', expires_in: 600 };
  }
  if (method === 'POST' && route === '/auth/otp/verify') {
    const phone = `+245${String(body.phone ?? '').replace(/\D/g, '').slice(-9)}`;
    if (body.code !== '123456') fail(422, 'Código errado ou expirado.', 'code');
    let u = users.find((x) => x.phone === phone);
    if (!u) { u = { id: nextId++, phone, name: (body.name as string) || null, role: 'customer', locale: 'pt' }; users.push(u); }
    const t = `demo|${u.id}|${Math.random().toString(36).slice(2)}`;
    sessions.set(t, u.id);
    return { token: t, is_new: false, user: u };
  }
  if (method === 'POST' && route === '/auth/login') {
    // démonstration : tous les comptes ont le mot de passe kumpra123 (ou celui choisi pendant la visite)
    const login = String(body.login ?? '').trim().toLowerCase();
    const phone = `+245${login.replace(/\D/g, '').slice(-9)}`;
    const u = users.find((x) => x.phone === phone || (login.includes('@') && x.email?.toLowerCase() === login));
    if (!u || String(body.password ?? '') !== (demoPasswords.get(u.id) ?? 'kumpra123')) fail(422, 'O número/e-mail ou a palavra-passe não estão corretos.', 'login');
    const t = `demo|${u.id}|${Math.random().toString(36).slice(2)}`;
    sessions.set(t, u.id);
    return { token: t, is_new: false, user: { ...u, has_password: true } };
  }
  if (method === 'POST' && route === '/auth/register') {
    const phone = `+245${String(body.phone ?? '').replace(/\D/g, '').slice(-9)}`;
    if (!/^\+2459\d{8}$/.test(phone)) fail(422, 'Número de telemóvel inválido.', 'phone');
    if (users.some((x) => x.phone === phone)) fail(422, 'Já existe uma conta com este número.', 'phone');
    if (String(body.password ?? '').length < 8 || body.password !== body.password_confirmation) fail(422, 'A palavra-passe deve ter pelo menos 8 caracteres e ser igual nos dois campos.', 'password');
    const u: User = { id: nextId++, phone, name: String(body.name ?? ''), email: (body.email as string) || null, role: 'customer', locale: 'pt' };
    users.push(u);
    demoPasswords.set(u.id, String(body.password));
    const t = `demo|${u.id}|${Math.random().toString(36).slice(2)}`;
    sessions.set(t, u.id);
    return { token: t, is_new: true, user: { ...u, has_password: true } };
  }
  if (method === 'PUT' && route === '/me/password') {
    const u = need();
    if (String(body.password ?? '').length < 8 || body.password !== body.password_confirmation) fail(422, 'A palavra-passe deve ter pelo menos 8 caracteres e ser igual nos dois campos.', 'password');
    if (String(body.current_password ?? '') !== (demoPasswords.get(u.id) ?? 'kumpra123')) fail(422, 'A palavra-passe atual não está correta.', 'current_password');
    demoPasswords.set(u.id, String(body.password));
    return null;
  }
  if (route === '/admin/team' && method === 'GET') return { data: users.filter((u) => u.role === 'admin') };
  if ((route === '/admin/team' || route === '/admin/sellers') && method === 'POST') {
    const me = need();
    if (route === '/admin/team' && !me.is_owner) fail(403, 'Só a conta proprietária pode gerir os administradores.');
    const phone = `+245${String(body.phone ?? '').replace(/\D/g, '').slice(-9)}`;
    if (!body.name || phone.length !== 13) fail(422, 'Nome e telemóvel são obrigatórios.', 'phone');
    if (users.some((u) => u.phone === phone)) fail(422, 'Já existe uma conta com este número.', 'phone');
    const password = 'prov' + Math.random().toString(36).slice(2, 8);
    const u: User = { id: nextId++, phone, name: String(body.name), email: (body.email as string) ?? null, role: route === '/admin/team' ? 'admin' : 'seller', locale: 'pt', is_owner: false, is_active: true };
    users.push(u); demoPasswords.set(u.id, password);
    if (route === '/admin/team') return { data: u, password };
    if (!body.shop_name || !body.neighborhood) fail(422, 'Nome da loja e bairro são obrigatórios.', 'shop_name');
    const shop: Shop = { id: nextId++, name: String(body.shop_name), slug: slugify(String(body.shop_name)), description: (body.description as string) ?? null, phone, whatsapp: (body.whatsapp as string) ?? null, neighborhood: String(body.neighborhood), status: 'verified', status_reason: null, verified_at: now(), created_at: now() };
    shops.push(shop); shopOwner[shop.id] = u.id;
    return { data: shop, password };
  }
  if ((r = m(/^\/admin\/team\/(\d+)\/(activate|deactivate)$/)) && method === 'POST') {
    if (!need().is_owner) fail(403, 'Só a conta proprietária pode gerir os administradores.');
    const u = users.find((x) => x.id === Number(r![1]) && x.role === 'admin') ?? fail(404, 'Administrador não encontrado.');
    if (u.is_owner || u.id === need().id) fail(403, 'A conta proprietária não pode ser alterada.');
    u.is_active = r[2] === 'activate';
    return { data: u };
  }
  if ((r = m(/^\/admin\/users\/(\d+)\/password$/)) && method === 'POST') {
    const me = need('admin');
    const u = users.find((x) => x.id === Number(r![1])) ?? fail(404, 'Conta não encontrada.');
    if (u.role === 'admin' && (u.is_owner || u.id === me.id || !me.is_owner)) fail(403, 'Um admin muda a sua palavra-passe na sua própria conta.');
    const password = Math.random().toString(36).slice(2, 12).padEnd(10, '7');
    demoPasswords.set(u.id, password);
    return { password };
  }
  if (method === 'GET' && route === '/me') return { data: { ...need(), has_password: true } };
  if (method === 'POST' && route === '/auth/logout') { if (token) sessions.delete(token); return null; }

  if (route === '/categories' && method === 'GET') {
    const active = adminCategories.filter((c) => c.is_active).sort(catOrder);
    return { data: active.filter((c) => c.parent_id === null).map((c) => ({ ...c, children: active.filter((x) => x.parent_id === c.id) })) };
  }
  if (route === '/admin/categories') {
    need('admin');
    if (method === 'GET') return { data: [...adminCategories].sort(catOrder).map((c) => ({ ...c, products_count: products.filter((p) => p.category?.id === c.id).length })) };
    if (method === 'POST') {
      const names = (body.name ?? {}) as AdminCategory['names'];
      if (!names.pt || names.pt.length < 2) fail(422, 'Indique o nome em português.', 'name.pt');
      const parent = body.parent_id ? Number(body.parent_id) : null;
      if (parent && adminCategories.find((c) => c.id === parent)?.parent_id !== null) fail(422, 'Só dois níveis.', 'parent_id');
      let slug = slugify(names.pt!), i = 2;
      while (adminCategories.some((c) => c.slug === slug)) slug = `${slugify(names.pt!)}-${i++}`;
      const siblings = adminCategories.filter((c) => c.parent_id === parent);
      const cat: AdminCategory = { id: nextId++, parent_id: parent, slug, name: names.pt!, names, icon: (body.icon as string) || null, position: siblings.length, is_active: true };
      adminCategories.push(cat);
      return { data: cat };
    }
  }
  if ((r = m(/^\/admin\/categories\/(\d+)$/))) {
    need('admin');
    const cat = adminCategories.find((c) => c.id === Number(r![1])) ?? fail(404, 'Categoria não encontrada.');
    if (method === 'PATCH' || method === 'PUT') {
      if ('parent_id' in body) {
        const parent = body.parent_id ? Number(body.parent_id) : null;
        if (parent && (parent === cat.id || adminCategories.some((c) => c.parent_id === cat.id) || adminCategories.find((c) => c.id === parent)?.parent_id !== null)) fail(422, 'Só dois níveis.', 'parent_id');
        cat.parent_id = parent;
      }
      if (body.name) { cat.names = Object.fromEntries(Object.entries({ ...cat.names, ...(body.name as object) }).filter(([, v]) => v)); cat.name = cat.names.pt ?? cat.name; }
      if ('icon' in body) cat.icon = (body.icon as string) || null;
      if ('position' in body) cat.position = Number(body.position);
      if ('is_active' in body) cat.is_active = Boolean(body.is_active);
      return { data: cat };
    }
    if (method === 'DELETE') {
      if (adminCategories.some((c) => c.parent_id === cat.id) || products.some((p) => p.category?.id === cat.id)) fail(409, 'Esta categoria ainda contém produtos ou subcategorias.');
      adminCategories.splice(adminCategories.indexOf(cat), 1);
      return null;
    }
  }

  // --- vendeur ---
  if (route === '/seller/contract') {
    const u = need();
    const shopId = Number(Object.keys(shopOwner).find((id) => shopOwner[Number(id)] === u.id));
    if (method === 'GET') {
      const accepted = agreements[shopId] ?? null;
      return { data: { version: CONTRACT_VERSION, texts: demoContractTexts, accepted, needs_acceptance: !accepted?.current } satisfies SellerContract };
    }
    if (method === 'POST') {
      if (!shopId) fail(404, 'Crie primeiro a sua loja.');
      if (!body.accepted) fail(422, 'Marque a caixa para aceitar.', 'accepted');
      if (String(body.signer_name ?? '').trim().length < 3) fail(422, 'Escreva o seu nome completo.', 'signer_name');
      if (body.version !== CONTRACT_VERSION) fail(422, 'O contrato foi atualizado.', 'version');
      agreements[shopId] ??= { version: CONTRACT_VERSION, current: true, locale: String(body.locale ?? 'pt'), signer_name: String(body.signer_name).trim(), phone: u.phone, accepted_at: now(), ip: '127.0.0.1', channel: 'web', body_sha256: 'demo' };
      return { data: agreements[shopId] };
    }
  }
  if (route === '/seller/shop/identity') {
    need();
    const shop = myShop();
    const id = (identities[shop.id] ??= emptyIdentity());
    if (method === 'POST') {
      if (shop.status === 'verified' || shop.status === 'suspended') fail(403, 'A loja já foi validada.');
      if (body.document_type === 'national_id' || body.document_type === 'passport') id.document_type = body.document_type;
      if ('document_number' in body) id.document_number = (body.document_number as string) || null;
      for (const k of ['front', 'back', 'selfie'] as const) if (body[k]) id[`has_${k}`] = true;
      refreshIdentity(id);
      if (shop.status === 'rejected' && id.complete) { shop.status = 'pending'; shop.status_reason = null; }
    }
    return { data: id };
  }
  if (route === '/seller/shop') {
    const u = need();
    if (method === 'GET') return { data: withIdentity(myShop()) };
    if (method === 'POST') {
      if (Object.values(shopOwner).includes(u.id)) fail(409, 'Já tem uma loja.');
      if (!body.name || !body.neighborhood) fail(422, 'Nome e bairro são obrigatórios.', 'name');
      const shop: Shop = { id: nextId++, name: String(body.name), slug: String(body.name).toLowerCase().replace(/\W+/g, '-'), description: (body.description as string) ?? null, phone: u.phone, whatsapp: (body.whatsapp as string) ?? null, neighborhood: String(body.neighborhood), status: 'pending', status_reason: null, verified_at: null, created_at: now() };
      shops.push(shop); shopOwner[shop.id] = u.id;
      return { data: shop };
    }
    if (method === 'PATCH') {
      const shop = myShop(); Object.assign(shop, body);
      if (shop.status === 'rejected') shop.status = 'pending';
      return { data: shop };
    }
  }
  if (route === '/seller/products' && method === 'GET') {
    const shop = myShop();
    let mine = products.filter((p) => p.shop_id === shop.id && (!params.get('status') || p.status === params.get('status'))).reverse().map(withFavs);
    if (params.get('favorited') === '1') mine = mine.filter((p) => p.favorites_count > 0).sort((a, b) => b.favorites_count - a.favorites_count);
    return page(mine);
  }
  if (route === '/seller/products' && method === 'POST') {
    const shop = myShop();
    const p = productFromBody(body, { id: nextId++, shop_id: shop.id, slug: String(body.name).toLowerCase().replace(/\W+/g, '-'), images: [] });
    products.push(p);
    return { data: p };
  }
  if ((r = m(/^\/seller\/products\/(\d+)$/))) {
    const shop = myShop();
    const i = products.findIndex((p) => p.id === Number(r![1]) && p.shop_id === shop.id);
    if (i < 0) fail(404, 'Produto não encontrado.');
    if (method === 'GET') return { data: products[i] };
    if (method === 'PUT' || method === 'PATCH') { products[i] = productFromBody(body, products[i]); return { data: products[i] }; }
    if (method === 'DELETE') { products[i].status = 'archived'; return null; }
  }
  if ((r = m(/^\/seller\/products\/(\d+)\/promotion$/))) {
    const shop = myShop();
    const p = products.find((x) => x.id === Number(r![1]) && x.shop_id === shop.id) ?? fail(404, 'Produto não encontrado.');
    if (method === 'POST') {
      const percent = Number(body.percent);
      if (!(percent >= 5 && percent <= 70)) fail(422, 'Desconto entre 5 e 70 %.', 'percent');
      p.variants = p.variants.map((v) => {
        const base = v.compare_at_price ?? v.price;
        return { ...v, price: Math.max(1, Math.round((base * (100 - percent)) / 100 / 50) * 50), compare_at_price: base };
      });
    } else if (method === 'DELETE') {
      p.variants = p.variants.map((v) => ({ ...v, price: v.compare_at_price ?? v.price, compare_at_price: null }));
    }
    p.price_from = Math.min(...p.variants.map((v) => v.price));
    const fans = p.status === 'active' ? favoriteCounts[p.id] ?? 0 : 0;
    return { data: withFavs(p), message: method === 'POST' ? `Promoção aplicada: ${fans} cliente(s) avisado(s).` : 'Promoção retirada.' };
  }
  if ((r = m(/^\/seller\/products\/(\d+)\/images$/)) && method === 'POST') {
    const shop = myShop();
    const p = products.find((x) => x.id === Number(r![1]) && x.shop_id === shop.id) ?? fail(404, 'Produto não encontrado.');
    if (p.images.length >= 8) fail(422, 'Máximo 8 fotos por produto.', 'image');
    // démo : la photo n'est pas gardée, une vignette Kumpra la remplace
    p.images.push({ id: nextId++, url: '/icon.png', thumb_url: '/icon.png' });
    return { data: p };
  }
  if (route === '/seller/orders' && method === 'GET') {
    const shop = myShop();
    return page(orders.filter((o) => o.items.some((i) => i.shop_id === shop.id)).map((o) => sellerOrder(o, shop.id)));
  }
  if ((r = m(/^\/seller\/orders\/([\w-]+)\/(confirm|ready)$/)) && method === 'POST') {
    const shop = myShop(); const o = findOrder(r[1]);
    const mine = o.items.filter((i) => i.shop_id === shop.id);
    const from = r[2] === 'confirm' ? 'pending' : 'confirmed';
    if (!mine.some((i) => i.status === from)) fail(422, 'Esta ação já não é possível.', 'status');
    for (const i of mine) if (i.status === from) i.status = r[2] === 'confirm' ? 'confirmed' : 'ready';
    if (o.status === 'pending' && o.items.every((i) => i.status !== 'pending')) o.status = 'confirmed';
    return { data: sellerOrder(o, shop.id) };
  }

  // --- admin ---
  if (route.startsWith('/admin')) need('admin');
  if (route === '/seller/payouts' && method === 'GET') {
    const shop = myShop();
    const b = demoBalances(shop.id)[0];
    const mine = payouts.filter((p) => p.shop_id === shop.id).sort((a, c) => c.id - a.id);
    return { data: {
      balance: { net: b?.net ?? 0, gross: b?.gross ?? 0, commission: b?.commission ?? 0, awaiting_cash: b?.awaiting_cash ?? 0, pending_payouts: mine.filter((p) => p.status === 'pending').reduce((s, p) => s + p.net_amount, 0) },
      payouts: mine,
    } };
  }
  if (route.startsWith('/admin/payouts')) need('admin');
  if (route === '/admin/payouts/balances' && method === 'GET') return { data: demoBalances() };
  if (route === '/admin/payouts' && method === 'GET') {
    const st = params.get('status');
    return page(payouts.filter((p) => !st || p.status === st).sort((a, b) => b.id - a.id));
  }
  if (route === '/admin/payouts' && method === 'POST') {
    const shopId = Number(body.shop_id);
    const b = demoBalances(shopId)[0];
    if (!b || b.net === 0) fail(422, 'Nada a pagar a esta loja por agora.', 'shop_id');
    const items = orders.filter((o) => o.delivery?.status === 'delivered' && o.delivery.reconciled && o.items.some((i) => i.shop_id === shopId)).map((o) => paidKey(o, shopId))
      .filter((k) => !payouts.some((p) => p.items.includes(k)));
    const p = { id: nextId++, shop_id: shopId, items, shop: { id: shopId, name: b.shop.name, phone: b.shop.phone }, period_start: daysAgo(7).slice(0, 10), period_end: now().slice(0, 10),
      gross_amount: b.gross, commission_amount: b.commission, net_amount: b.net, status: 'pending' as const, method: null, reference: null, paid_at: null, items_count: b.items, created_at: now() };
    payouts.push(p);
    return { data: p };
  }
  if ((r = m(/^\/admin\/payouts\/(\d+)\/pay$/)) && method === 'POST') {
    const p = payouts.find((x) => x.id === Number(r![1])) ?? fail(404, 'Pagamento não encontrado.');
    if (p.status === 'paid') fail(422, 'Este pagamento já foi feito.', 'payout');
    if (body.method === 'orange_money' && !body.reference) fail(422, 'Indique a referência Orange Money.', 'reference');
    Object.assign(p, { status: 'paid', method: body.method === 'orange_money' ? 'orange_money' : 'cash', reference: (body.reference as string) || null, paid_at: now() });
    return { data: p };
  }
  if ((r = m(/^\/admin\/payouts\/(\d+)$/)) && method === 'DELETE') {
    const i = payouts.findIndex((x) => x.id === Number(r![1]) && x.status === 'pending');
    if (i < 0) fail(422, 'Este pagamento já foi feito.', 'payout');
    payouts.splice(i, 1);
    return null;
  }
  if (route === '/admin/dashboard' && method === 'GET') return { data: demoDashboard(params.get('date'), params.get('from'), params.get('to')) };
  if (route === '/admin/shops' && method === 'GET') {
    const st = params.get('status');
    return page(shops.filter((s) => !st || s.status === st).map((s) => ({ ...withIdentity(s), owner: users.find((u) => u.id === shopOwner[s.id]) })));
  }
  if ((r = m(/^\/admin\/shops\/(\d+)\/(approve|reject|suspend)$/)) && method === 'POST') {
    const shop = shops.find((s) => s.id === Number(r![1])) ?? fail(404, 'Loja não encontrada.');
    if (r[2] !== 'approve' && !body.reason) fail(422, 'Indique o motivo.', 'reason');
    const allowed = { approve: ['pending', 'rejected', 'suspended'], reject: ['pending'], suspend: ['verified'] }[r[2] as 'approve'];
    if (!allowed.includes(shop.status)) fail(422, 'Mudança de estado impossível.', 'status');
    if (r[2] === 'approve' && shop.status !== 'suspended' && !identities[shop.id]?.complete) fail(422, 'Dossier de identidade incompleto.', 'identity');
    if (r[2] === 'approve' && shop.status !== 'suspended' && !agreements[shop.id]?.current) fail(422, 'Contrato de vendedor ainda não aceite.', 'contract');
    shop.status = ({ approve: 'verified', reject: 'rejected', suspend: 'suspended' } as const)[r[2] as 'approve'];
    shop.status_reason = (body.reason as string) ?? null;
    if (shop.status === 'verified') { shop.verified_at = now(); const owner = users.find((u) => u.id === shopOwner[shop.id]); if (owner && owner.role === 'customer') owner.role = 'seller'; }
    return { data: shop };
  }
  // produits saisis par l'admin pour le compte d'une boutique (publiés sans modération)
  if ((r = m(/^\/admin\/shops\/(\d+)$/)) && method === 'GET') {
    need('admin');
    const shop = shops.find((s) => s.id === Number(r![1])) ?? fail(404, 'Loja não encontrada.');
    return { data: { ...withIdentity(shop), owner: users.find((u) => u.id === shopOwner[shop.id]) } };
  }
  if ((r = m(/^\/admin\/shops\/(\d+)\/products$/))) {
    need('admin');
    const shop = shops.find((s) => s.id === Number(r![1])) ?? fail(404, 'Loja não encontrada.');
    if (method === 'GET') return page(products.filter((p) => p.shop_id === shop.id).reverse());
    if (method === 'POST') {
      if (shop.status !== 'verified') fail(403, 'A loja tem de ser aprovada antes de lhe adicionar produtos.');
      const p = productFromBody(body, { id: nextId++, shop_id: shop.id, slug: String(body.name).toLowerCase().replace(/\W+/g, '-'), images: [] });
      if (p.status !== 'draft') p.status = 'active';
      products.push(p);
      return { data: p };
    }
  }
  if ((r = m(/^\/admin\/products\/(\d+)$/))) {
    need('admin');
    const i = products.findIndex((p) => p.id === Number(r![1]));
    if (i < 0) fail(404, 'Produto não encontrado.');
    if (method === 'GET') return { data: { ...products[i], shop: { id: products[i].shop_id, name: shops.find((s) => s.id === products[i].shop_id)?.name ?? '', neighborhood: null } } };
    if (method === 'PUT') { products[i] = productFromBody(body, products[i]); if (products[i].status !== 'draft') products[i].status = 'active'; return { data: products[i] }; }
  }
  if ((r = m(/^\/admin\/products\/(\d+)\/images$/)) && method === 'POST') {
    need('admin');
    const p = products.find((x) => x.id === Number(r![1])) ?? fail(404, 'Produto não encontrado.');
    if (p.images.length >= 8) fail(422, 'Máximo 8 fotos por produto.', 'image');
    p.images.push({ id: nextId++, url: '/icon.png', thumb_url: '/icon.png' });
    return { data: p };
  }
  if (route === '/admin/products' && method === 'GET') {
    const st = params.get('status');
    const shopId = Number(params.get('shop_id')) || 0;
    const text = (params.get('q') ?? '').toLowerCase();
    return page(products
      .filter((p) => (st ? p.status === st : p.status !== 'archived') && (!shopId || p.shop_id === shopId) && (!text || p.name.toLowerCase().includes(text)))
      .map((p) => ({ ...p, shop: { id: p.shop_id, name: shops.find((s) => s.id === p.shop_id)?.name ?? '', neighborhood: null } })));
  }
  if ((r = m(/^\/admin\/products\/(\d+)\/(approve|reject)$/)) && method === 'POST') {
    const p = products.find((x) => x.id === Number(r![1])) ?? fail(404, 'Produto não encontrado.');
    if (r[2] === 'reject' && !body.reason) fail(422, 'Indique o motivo.', 'reason');
    p.status = r[2] === 'approve' ? 'active' : 'rejected';
    p.status_reason = (body.reason as string) ?? null;
    return { data: p };
  }

  if (route === '/banners' && method === 'GET') return { data: banners.filter((b) => b.is_active).sort((a, b) => a.position - b.position) };
  if (route === '/admin/banners') {
    need('admin');
    if (method === 'GET') return { data: [...banners].sort((a, b) => a.position - b.position || b.id - a.id) };
    if (method === 'POST') {
      const banner = bannerFromBody(body, { id: nextId++, title: '', subtitle: null, cta: null, color: '#0F6B4F', image_url: null, link_type: 'none', link_value: null, position: 0, is_active: true, starts_at: null, ends_at: null });
      banners.push(banner);
      return { data: banner };
    }
  }
  if ((r = m(/^\/admin\/banners\/(\d+)$/))) {
    need('admin');
    const i = banners.findIndex((b) => b.id === Number(r![1]));
    if (i < 0) fail(404, 'Promoção não encontrada.');
    if (method === 'POST') { banners[i] = bannerFromBody(body, banners[i]); return { data: banners[i] }; }
    if (method === 'DELETE') { banners.splice(i, 1); return null; }
  }

  if (route === '/admin/reviews' && method === 'GET') {
    need('admin');
    const max = Number(params.get('max_rating') ?? 5);
    return page(reviews.filter((x) => x.rating <= max).sort((a, b) => b.id - a.id));
  }
  if ((r = m(/^\/admin\/reviews\/(\d+)\/(hide|publish)$/)) && method === 'POST') {
    need('admin');
    const review = reviews.find((x) => x.id === Number(r![1])) ?? fail(404, 'Avaliação não encontrada.');
    review.status = r[2] === 'hide' ? 'hidden' : 'published';
    return { data: review };
  }

  if (route === '/delivery-zones' && method === 'GET') {
    return { data: zones.filter((z) => z.is_active).map(({ neighborhood, min_minutes, max_minutes, ride_minutes }) => ({ neighborhood, min_minutes, max_minutes, ride_minutes })), default: defaultEstimate };
  }
  if (route === '/admin/delivery-zones') {
    need('admin');
    if (method === 'GET') return { data: zones, default: defaultEstimate };
    if (method === 'POST') {
      const name = String(body.neighborhood ?? '').trim();
      if (name.length < 2) fail(422, 'Indique o bairro.', 'neighborhood');
      if (zones.some((z) => z.neighborhood.toLowerCase() === name.toLowerCase())) fail(422, 'Este bairro já existe.', 'neighborhood');
      const zone: DeliveryZone = { id: nextId++, neighborhood: name, ...zoneTimes(body), ride_minutes: Number(body.ride_minutes) || 30, position: zones.length + 1, is_active: true };
      zones.push(zone);
      return { data: zone };
    }
  }
  if ((r = m(/^\/admin\/delivery-zones\/(\d+)$/))) {
    need('admin');
    const i = zones.findIndex((z) => z.id === Number(r![1]));
    if (i < 0) fail(404, 'Bairro não encontrado.');
    if (method === 'DELETE') { zones.splice(i, 1); return null; }
    if (method === 'PATCH') {
      Object.assign(zones[i], zoneTimes(body), body.ride_minutes ? { ride_minutes: Number(body.ride_minutes) } : {}, 'is_active' in body ? { is_active: Boolean(body.is_active) } : {});
      return { data: zones[i] };
    }
  }
  if ((r = m(/^\/admin\/orders\/([\w-]+)\/eta$/)) && method === 'POST') {
    need('admin');
    const o = findOrder(r[1]);
    if (['delivered', 'cancelled', 'returned'].includes(o.status)) fail(422, 'Esta encomenda já está fechada.', 'status');
    const { min_minutes: min, max_minutes: max } = zoneTimes(body, 5);
    o.eta = { from: inMinutes(now(), min), to: inMinutes(now(), max) };
    return { data: adminOrder(o) };
  }

  if (route === '/admin/orders' && method === 'GET') {
    const st = params.get('status');
    return page(orders.filter((o) => !st || o.status === st).map(adminOrder));
  }
  if ((r = m(/^\/admin\/orders\/([\w-]+)\/assign$/)) && method === 'POST') {
    const o = findOrder(r[1]);
    if (o.status !== 'confirmed') fail(422, 'Só uma encomenda confirmada pode ser atribuída.', 'status');
    const courier = users.find((u) => u.id === Number(body.courier_id) && u.role === 'courier') ?? fail(422, 'Estafeta inválido.', 'courier_id');
    o.status = 'preparing';
    o.delivery = { id: nextId++, status: 'assigned', courier_id: courier.id, cash_collected: null, delivered_at: null, reconciled: false };
    return { data: adminOrder(o) };
  }
  if ((r = m(/^\/admin\/orders\/([\w-]+)\/cancel$/)) && method === 'POST') {
    const o = findOrder(r[1]);
    if (!body.reason) fail(422, 'Indique o motivo.', 'reason');
    if (!['pending', 'confirmed', 'preparing'].includes(o.status)) fail(422, 'Já não é possível cancelar.', 'status');
    o.status = 'cancelled'; o.cancellation_reason = String(body.reason);
    return { data: adminOrder(o) };
  }
  if ((r = m(/^\/admin\/reports\/(sales|deliveries|payouts)$/)) && method === 'GET') {
    need('admin');
    return demoReport(r[1], params);
  }
  if (route === '/admin/couriers' && method === 'GET') {
    need('admin');
    return users.filter((u) => u.role === 'courier').map((u): Courier => {
      const active = orders.filter((o) => o.delivery?.courier_id === u.id && ['assigned', 'picked_up'].includes(o.delivery.status));
      const zones = [...new Set(active.map((o) => o.neighborhood))];
      return {
        ...u,
        active_deliveries: active.length, zones,
        to_collect: active.reduce((t, o) => t + o.items.reduce((s, i) => s + i.line_total, 0) + o.delivery_fee, 0),
        delivered_today: orders.filter((o) => o.delivery?.courier_id === u.id && o.delivery.status === 'delivered' && o.delivery.delivered_at?.slice(0, 10) === now().slice(0, 10)).length,
        cash_in_hand: orders.filter((o) => o.delivery?.courier_id === u.id && o.delivery.status === 'delivered' && !o.delivery.reconciled).reduce((s, o) => s + (o.delivery!.cash_collected ?? 0), 0),
        last_activity_at: orders.filter((o) => o.delivery?.courier_id === u.id).map((o) => o.delivery!.delivered_at ?? o.created_at).sort().pop() ?? null,
      };
    }).sort((a, b) => b.active_deliveries - a.active_deliveries);
  }
  if ((r = m(/^\/admin\/couriers\/(\d+)$/)) && method === 'GET') {
    need('admin');
    const u = users.find((x) => x.id === Number(r![1]) && x.role === 'courier') ?? fail(404, 'Estafeta não encontrado.');
    const mine = orders.filter((o) => o.delivery?.courier_id === u.id);
    const active = mine.filter((o) => ['assigned', 'picked_up'].includes(o.delivery!.status));
    const done = mine.filter((o) => ['delivered', 'failed'].includes(o.delivery!.status));
    const due = (o: DemoOrder) => o.items.reduce((s, i) => s + i.line_total, 0) + o.delivery_fee;
    const zoneCount = active.reduce<Record<string, number>>((z, o) => ({ ...z, [o.neighborhood]: (z[o.neighborhood] ?? 0) + 1 }), {});
    const today = now().slice(0, 10);
    const detail: CourierDetail = {
      ...u, is_active: true,
      stats: {
        active: active.length, to_collect: active.reduce((t, o) => t + due(o), 0),
        cash_in_hand: done.filter((o) => o.delivery!.status === 'delivered' && !o.delivery!.reconciled).reduce((t, o) => t + (o.delivery!.cash_collected ?? 0), 0),
        delivered_today: done.filter((o) => o.delivery!.status === 'delivered' && o.delivery!.delivered_at?.slice(0, 10) === today).length,
        delivered_7d: done.filter((o) => o.delivery!.status === 'delivered').length,
        delivered_total: done.filter((o) => o.delivery!.status === 'delivered').length,
        failed_total: done.filter((o) => o.delivery!.status === 'failed').length,
        avg_minutes: done.length ? 48 : null,
      },
      zones: Object.entries(zoneCount).sort((a, b) => b[1] - a[1]).map(([neighborhood, count]) => ({ neighborhood, count })),
      active: active.map((o) => ({ id: o.delivery!.id, reference: o.reference, status: o.delivery!.status, neighborhood: o.neighborhood, landmark: o.landmark, phone: o.phone,
        latitude: null, longitude: null, payment_method: 'cash_on_delivery', cash_to_collect: due(o),
        shops: [...new Set(o.items.map((i) => shops.find((x) => x.id === i.shop_id)?.name ?? ''))], assigned_at: o.created_at, picked_up_at: o.delivery!.status === 'picked_up' ? o.created_at : null })),
      history: done.map((o) => ({ id: o.delivery!.id, reference: o.reference, status: o.delivery!.status, neighborhood: o.neighborhood, cash_to_collect: due(o),
        cash_collected: o.delivery!.cash_collected, reconciled_at: o.delivery!.reconciled ? o.delivery!.delivered_at : null, failure_reason: null, at: o.delivery!.delivered_at })),
    };
    return { data: detail };
  }
  if (route === '/admin/couriers' && method === 'POST') {
    const phone = `+245${String(body.phone ?? '').replace(/\D/g, '').slice(-9)}`;
    if (!body.name || phone.length !== 13) fail(422, 'Nome e telemóvel são obrigatórios.', 'phone');
    const u: User = { id: nextId++, phone, name: String(body.name), role: 'courier', locale: 'pt' };
    users.push(u);
    return { data: u };
  }
  if (route === '/admin/deliveries/pending-cash' && method === 'GET') {
    return page(orders.filter((o) => o.delivery?.status === 'delivered' && !o.delivery.reconciled).map((o): CashDelivery => {
      const a = adminOrder(o); const courier = users.find((u) => u.id === o.delivery!.courier_id);
      return { id: o.delivery!.id, order_reference: o.reference, cash_to_collect: a.total, cash_collected: o.delivery!.cash_collected, delivered_at: o.delivery!.delivered_at, code_confirmed: o.delivery!.id % 3 === 0 ? null : true, courier: courier ? { id: courier.id, name: courier.name, phone: courier.phone } : null, customer: a.customer! };
    }));
  }
  if ((r = m(/^\/admin\/deliveries\/(\d+)\/reconcile$/)) && method === 'POST') {
    const o = orders.find((x) => x.delivery?.id === Number(r![1])) ?? fail(404, 'Entrega não encontrada.');
    o.delivery!.reconciled = true;
    return { data: { id: o.delivery!.id } };
  }

  if (route === '/admin/cash/daily' && method === 'GET') {
    const to = params.get('to') ?? new Date().toISOString().slice(0, 10);
    const from = params.get('from') ?? new Date(Date.parse(to) - 13 * 864e5).toISOString().slice(0, 10);
    const rows = new Map<string, CashDay>();
    for (const o of orders) {
      const d = o.delivery;
      if (d?.status !== 'delivered' || !d.delivered_at) continue;
      const day = d.delivered_at.slice(0, 10);
      if (day < from || day > to) continue;
      const courier = users.find((u) => u.id === d.courier_id);
      const key = `${day}-${d.courier_id}`;
      const r = rows.get(key) ?? { day, courier: courier ? { id: courier.id, name: courier.name, phone: courier.phone } : null, deliveries: 0, expected: 0, collected: 0, difference: 0, pending_deliveries: 0, pending_amount: 0 };
      const expected = adminOrder(o).total;
      r.deliveries++; r.expected += expected; r.collected += d.cash_collected ?? 0; r.difference = r.collected - r.expected;
      if (!d.reconciled) { r.pending_deliveries++; r.pending_amount += d.cash_collected ?? 0; }
      rows.set(key, r);
    }
    return { from, to, data: [...rows.values()].sort((a, b) => b.day.localeCompare(a.day)) };
  }
  if (route === '/admin/cash/reconcile-day' && method === 'POST') {
    let n = 0;
    for (const o of orders) {
      const d = o.delivery;
      if (d?.status === 'delivered' && !d.reconciled && d.courier_id === Number(body.courier_id) && d.delivered_at?.slice(0, 10) === body.day) { d.reconciled = true; n++; }
    }
    return { reconciled: n };
  }

  fail(404, `Rota de demonstração inexistente: ${method} ${route}`);
}

/** Rapports admin en démonstration : mêmes champs et totaux que l'API, calculés sur les fausses données. */
function demoReport(type: string, params: URLSearchParams) {
  const from = params.get('from'), to = params.get('to'), shopId = Number(params.get('shop_id')) || 0;
  const courierId = Number(params.get('courier_id')) || 0, method = params.get('payment_method'), status = params.get('status');
  const inPeriod = (iso: string) => (!from || iso.slice(0, 10) >= from) && (!to || iso.slice(0, 10) <= to);
  const courierName = (id: number | null | undefined) => { const u = users.find((x) => x.id === id); return u ? u.name ?? u.phone : null; };
  const perPage = Number(params.get('per_page')) || 50, pageNo = Number(params.get('page')) || 1;
  const paged = (rows: Record<string, unknown>[], summary: Record<string, number>) => ({
    type, summary, data: rows.slice((pageNo - 1) * perPage, pageNo * perPage),
    meta: { current_page: pageNo, last_page: Math.max(1, Math.ceil(rows.length / perPage)), total: rows.length },
  });
  const pay = 'cash_on_delivery'; // démo : tout est payé à la livraison
  if (type === 'sales') {
    const rows: Record<string, unknown>[] = [];
    const refs = new Set<string>();
    let fees = 0;
    for (const o of orders) {
      if (!inPeriod(o.created_at) || (method && method !== pay) || (courierId && o.delivery?.courier_id !== courierId)) continue;
      for (const it of o.items) {
        if (shopId && it.shop_id !== shopId) continue;
        if (status === null ? it.status === 'cancelled' : status !== 'all' && it.status !== status) continue;
        const commission = Math.round(it.line_total * COMMISSION);
        rows.push({ date: o.created_at, reference: o.reference, shop: shops.find((x) => x.id === it.shop_id)?.name ?? '', product: it.product_name,
          quantity: it.quantity, unit_price: it.unit_price, line_total: it.line_total, commission, seller_net: it.line_total - commission,
          status: it.status, payment_method: pay, payment_status: o.status === 'delivered' ? 'paid' : 'pending', courier: courierName(o.delivery?.courier_id) });
        if (!refs.has(o.reference)) { refs.add(o.reference); fees += o.delivery_fee; }
      }
    }
    const gross = rows.reduce((t, x) => t + (x.line_total as number), 0), commission = rows.reduce((t, x) => t + (x.commission as number), 0);
    return paged(rows, { orders: refs.size, items: rows.length, gross, commission, seller_net: gross - commission, delivery_fees: fees, kumpra_revenue: commission + fees });
  }
  if (type === 'deliveries') {
    const rows = orders.filter((o) => o.delivery && inPeriod(o.created_at) && (!courierId || o.delivery.courier_id === courierId)
      && (!status || o.delivery.status === status) && (!shopId || o.items.some((i) => i.shop_id === shopId)) && (!method || method === pay))
      .map((o) => {
        const total = o.items.reduce((t, i) => t + i.line_total, 0) + o.delivery_fee;
        return { date: o.created_at, reference: o.reference, courier: courierName(o.delivery!.courier_id), status: o.delivery!.status, payment_method: pay,
          order_total: total, cash_to_collect: total, cash_collected: o.delivery!.cash_collected, difference: o.delivery!.cash_collected === null ? null : o.delivery!.cash_collected - total,
          delivered_at: o.delivery!.delivered_at, reconciled_at: o.delivery!.reconciled ? o.delivery!.delivered_at : null };
      });
    const sum = (f: (x: typeof rows[number]) => number) => rows.reduce((t, x) => t + f(x), 0);
    const collected = sum((x) => x.cash_collected ?? 0), reconciled = sum((x) => (x.reconciled_at ? x.cash_collected ?? 0 : 0));
    return paged(rows, { deliveries: rows.length, to_collect: sum((x) => x.cash_to_collect), collected, reconciled, not_reconciled: collected - reconciled });
  }
  const rows = payouts.filter((p) => inPeriod(p.created_at) && (!shopId || p.shop_id === shopId) && (!status || p.status === status))
    .map((p) => ({ date: p.created_at, shop: p.shop?.name ?? '', period_start: p.period_start, period_end: p.period_end, gross: p.gross_amount,
      commission: p.commission_amount, net: p.net_amount, status: p.status, method: p.method, payment_reference: p.reference, paid_at: p.paid_at }));
  const net = rows.reduce((t, x) => t + x.net, 0), paid = rows.filter((x) => x.status === 'paid').reduce((t, x) => t + x.net, 0);
  return paged(rows, { payouts: rows.length, gross: rows.reduce((t, x) => t + x.gross, 0), commission: rows.reduce((t, x) => t + x.commission, 0), net, paid, to_pay: net - paid });
}
