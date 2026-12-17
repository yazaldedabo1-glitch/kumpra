'use server';
// Actions serveur de l'espace vendeur et de l'admin : chaque formulaire appelle l'API
// puis revient sur la page avec un message (?ok=… ou ?erro=…).
import { cookies, headers } from 'next/headers';
import { redirect } from 'next/navigation';
import { revalidatePath } from 'next/cache';
import { ApiError, LOCALE_COOKIE, TEMP_PASSWORD_COOKIE, TOKEN_COOKIE, api } from '@/lib/bo/api.ts';
import type { User } from '@/lib/bo/types.ts';
import { parseVariants } from '@/lib/bo/forms.ts';

// Cookie « Secure » seulement si la page est servie en https : sinon (site encore en http,
// certificat pas encore émis) le navigateur l'ignore et la connexion ramène sur /entrar.
async function secureCookie(): Promise<boolean> {
  const h = await headers();
  const proto = h.get('x-forwarded-proto')?.split(',')[0]?.trim();
  if (proto) return proto === 'https';
  const origin = h.get('origin') ?? h.get('referer') ?? '';
  return origin.startsWith('https://');
}

const str = (f: FormData, k: string) => String(f.get(k) ?? '').trim();
// Chemin interne uniquement (pas de redirection vers un autre site) ; garde les filtres, retire l'ancien message.
const safePath = (to: string) => {
  if (!to.startsWith('/') || to.startsWith('//') || to.includes('\\')) return '';
  const url = new URL(to, 'http://x');
  url.searchParams.delete('ok');
  url.searchParams.delete('erro');
  return url.pathname + url.search;
};
const back = (f: FormData) => safePath(str(f, '_back')) || '/vendedor';
const withMsg = (path: string, key: 'ok' | 'erro', msg: string) => `${path}${path.includes('?') ? '&' : '?'}${key}=${encodeURIComponent(msg)}`;

async function run(f: FormData, call: () => Promise<unknown>, okMsg = '1', okFrom?: () => string) {
  const path = back(f);
  try {
    await call();
  } catch (e) {
    if (e instanceof ApiError) redirect(withMsg(path, 'erro', e.firstMessage));
    throw e;
  }
  // _done : page où revenir après un succès (sinon la page du formulaire)
  const done = safePath(str(f, '_done')) || path;
  revalidatePath(done.split('?')[0]);
  redirect(withMsg(done, 'ok', okFrom ? okFrom() : okMsg));
}

// --- connexion ---
export async function requestCode(f: FormData) {
  const phone = str(f, 'phone');
  let res: { phone: string; message: string };
  try {
    res = await api('POST', '/auth/otp/request', { phone }, { auth: false });
  } catch (e) {
    if (e instanceof ApiError) redirect(withMsg('/entrar?modo=codigo', 'erro', e.firstMessage));
    throw e;
  }
  redirect(`/entrar?modo=codigo&tel=${encodeURIComponent(res.phone)}&msg=${encodeURIComponent(res.message)}`);
}

export async function verifyCode(f: FormData) {
  const phone = str(f, 'phone');
  let res: { token: string; user: User };
  try {
    res = await api('POST', '/auth/otp/verify', { phone, code: str(f, 'code'), device_name: 'Kumpra web' }, { auth: false });
  } catch (e) {
    if (e instanceof ApiError) redirect(`/entrar?modo=codigo&tel=${encodeURIComponent(phone)}&erro=${encodeURIComponent(e.firstMessage)}`);
    throw e;
  }
  await signedIn(res);
}

/** Garde le jeton de connexion puis ouvre l'espace du rôle (admin, vendeur). */
async function signedIn(res: { token: string; user: User }) {
  (await cookies()).set(TOKEN_COOKIE, res.token, { httpOnly: true, secure: await secureCookie(), sameSite: 'lax', path: '/', maxAge: 60 * 60 * 24 * 30 });
  redirect(res.user.role === 'admin' ? '/admin' : '/vendedor');
}

/** Connexion par numéro ou e-mail + mot de passe (sans SMS). */
export async function passwordLogin(f: FormData) {
  let res: { token: string; user: User };
  try {
    res = await api('POST', '/auth/login', { login: str(f, 'login'), password: String(f.get('password') ?? ''), device_name: 'Kumpra web' }, { auth: false });
  } catch (e) {
    if (e instanceof ApiError) redirect(withMsg(`/entrar?login=${encodeURIComponent(str(f, 'login'))}`, 'erro', e.firstMessage));
    throw e;
  }
  await signedIn(res);
}

/** Création de compte (vendeur ou client) avec mot de passe ; la boutique se crée ensuite dans l'espace vendeur. */
export async function register(f: FormData) {
  let res: { token: string; user: User };
  try {
    res = await api('POST', '/auth/register', {
      name: str(f, 'name'), phone: str(f, 'phone'), email: str(f, 'email') || null,
      password: String(f.get('password') ?? ''), password_confirmation: String(f.get('password_confirmation') ?? ''), device_name: 'Kumpra web',
    }, { auth: false });
  } catch (e) {
    if (e instanceof ApiError) redirect(withMsg('/entrar?modo=criar', 'erro', e.firstMessage));
    throw e;
  }
  await signedIn(res);
}

/** Choisir ou changer son mot de passe (l'ancien est demandé s'il existe). */
export async function changePassword(f: FormData) {
  await run(f, () => api('PUT', '/me/password', {
    current_password: String(f.get('current_password') ?? '') || undefined,
    password: String(f.get('password') ?? ''), password_confirmation: String(f.get('password_confirmation') ?? ''),
  }));
}

/**
 * Admin : mot de passe provisoire pour un livreur ou un vendeur. Il n'est jamais mis dans l'adresse :
 * un cookie de courte durée le montre une fois sur la page, à transmettre à la personne.
 */
/** Mot de passe provisoire montré une seule fois à l'admin (cookie court, jamais dans l'adresse). */
async function showTempPassword(who: string, password: string) {
  (await cookies()).set(TEMP_PASSWORD_COOKIE, JSON.stringify({ who, password }), { httpOnly: true, secure: await secureCookie(), sameSite: 'strict', path: '/admin', maxAge: 120 });
}

export async function resetUserPassword(f: FormData) {
  await run(f, async () => {
    const { password } = await api<{ password: string }>('POST', `/admin/users/${Number(str(f, 'user_id'))}/password`);
    await showTempPassword(str(f, 'who'), password);
  });
}

/** Propriétaire : nouvel admin avec un mot de passe provisoire. */
export async function createAdmin(f: FormData) {
  await run(f, async () => {
    const { password } = await api<{ password: string }>('POST', '/admin/team', { name: str(f, 'name'), phone: str(f, 'phone'), email: str(f, 'email') || null });
    await showTempPassword(str(f, 'name'), password);
  });
}

export async function setAdminActive(f: FormData) {
  await run(f, () => api('POST', `/admin/team/${Number(str(f, 'user_id'))}/${str(f, 'active') === '1' ? 'activate' : 'deactivate'}`));
}

/** Compte vendeur + boutique validée, pour un vendeur qui ne peut pas s'inscrire seul. */
export async function createSeller(f: FormData) {
  await run(f, async () => {
    const { password } = await api<{ password: string }>('POST', '/admin/sellers', {
      name: str(f, 'name'), phone: str(f, 'phone'), email: str(f, 'email') || null, shop_name: str(f, 'shop_name'),
      neighborhood: str(f, 'neighborhood'), whatsapp: str(f, 'whatsapp') || null, description: str(f, 'description') || null,
    });
    await showTempPassword(str(f, 'name'), password);
  });
}

export async function logout() {
  try { await api('POST', '/auth/logout'); } catch { /* jeton déjà invalide */ }
  (await cookies()).delete(TOKEN_COOKIE);
  redirect('/entrar');
}

export async function setLocale(f: FormData) {
  (await cookies()).set(LOCALE_COOKIE, str(f, 'locale'), { path: '/', maxAge: 60 * 60 * 24 * 365, sameSite: 'lax' });
  redirect(back(f));
}

// --- vendeur ---
export async function saveShop(f: FormData) {
  const body = { name: str(f, 'name'), neighborhood: str(f, 'neighborhood'), description: str(f, 'description') || null, whatsapp: str(f, 'whatsapp') || null };
  await run(f, () => api(str(f, '_method') === 'PATCH' ? 'PATCH' : 'POST', '/seller/shop', body));
}

/**
 * Dossier d'identité : type de pièce, puis chaque fichier dans sa propre requête
 * (le serveur limite la taille d'un envoi ; un réseau lent coupe moins souvent).
 */
export async function saveIdentity(f: FormData) {
  await run(f, async () => {
    const type = str(f, 'document_type');
    if (type) await api('POST', '/seller/shop/identity', { document_type: type, document_number: str(f, 'document_number') || null });
    for (const key of ['front', 'back', 'selfie']) {
      const file = f.get(key);
      if (!(file instanceof File) || file.size === 0) continue;
      const data = new FormData();
      data.set(key, file);
      await api('POST', '/seller/shop/identity', data);
    }
  });
}

/** Contrat vendeur : case cochée, nom, langue lue, version lue (refusée si le contrat a changé entre-temps). */
export async function acceptContract(f: FormData) {
  await run(f, () => api('POST', '/seller/contract', {
    version: str(f, 'version'),
    locale: str(f, 'locale'),
    signer_name: str(f, 'signer_name'),
    accepted: f.get('accepted') === 'on',
    channel: 'web',
  }));
}

/** Fichiers choisis dans un champ « file » (un champ vide envoie un fichier sans nom ni contenu). */
const files = (f: FormData, key: string) => f.getAll(key).filter((v): v is File => v instanceof File && v.size > 0).slice(0, 8);

/**
 * Produits saisis par le vendeur, ou par l'admin pour le compte d'une boutique (_scope=admin).
 * L'API vérifie le rôle : ce champ choisit seulement les adresses à appeler.
 */
const productScope = (f: FormData) => {
  const admin = str(f, '_scope') === 'admin';
  return {
    api: admin ? '/admin/products' : '/seller/products',
    create: admin ? `/admin/shops/${Number(str(f, 'shop_id'))}/products` : '/seller/products',
    page: admin ? '/admin/produtos' : '/vendedor/produtos',
    list: admin ? `/admin/produtos?loja=${Number(str(f, 'shop_id'))}` : '/vendedor/produtos',
  };
};

/** Envoie les photos une par une ; renvoie le premier message d'erreur, s'il y en a un. */
async function sendPhotos(base: string, productId: number | string, photos: File[]): Promise<string | null> {
  for (const photo of photos) {
    const data = new FormData();
    data.set('image', photo);
    try {
      await api('POST', `${base}/${Number(productId)}/images`, data);
    } catch (e) {
      if (e instanceof ApiError) return e.firstMessage;
      throw e;
    }
  }
  return null;
}

export async function saveProduct(f: FormData) {
  const id = str(f, 'id');
  const scope = productScope(f);
  const body = {
    name: str(f, 'name'),
    description: str(f, 'description') || null,
    category_id: Number(str(f, 'category_id')),
    draft: str(f, 'intent') === 'draft',
    variants: parseVariants(f),
  };
  if (id) {
    await run(f, () => api('PUT', `${scope.api}/${Number(id)}`, body));
    return;
  }
  // nouveau produit : création, puis photos choisies dans le même formulaire, puis sa fiche (section Fotos)
  let created: { data: { id: number } };
  try {
    created = await api('POST', scope.create, body);
  } catch (e) {
    if (e instanceof ApiError) redirect(withMsg(back(f), 'erro', e.firstMessage));
    throw e;
  }
  const problem = await sendPhotos(scope.api, created.data.id, files(f, 'photos'));
  const page = `${scope.page}/${created.data.id}`;
  revalidatePath(scope.list);
  redirect(`${withMsg(page, problem ? 'erro' : 'ok', problem ?? '1')}#fotos`);
}

export async function uploadImage(f: FormData) {
  const photos = files(f, 'image');
  const scope = productScope(f);
  await run(f, async () => {
    const problem = await sendPhotos(scope.api, str(f, 'id'), photos);
    if (problem) throw new ApiError(422, problem);
  });
}

export async function archiveProduct(f: FormData) {
  await run(f, () => api('DELETE', `/seller/products/${str(f, 'id')}`));
}

/** Promotion rapide (-x %) : le message de l'API dit combien de clients ont été prévenus. */
export async function promoteProduct(f: FormData) {
  let message = '1';
  await run(f, async () => {
    const res = await api<{ message?: string }>('POST', `/seller/products/${Number(str(f, 'id'))}/promotion`, { percent: Number(str(f, 'percent')) });
    message = res.message ?? '1';
  }, undefined, () => message);
}

export async function endPromotion(f: FormData) {
  await run(f, () => api('DELETE', `/seller/products/${Number(str(f, 'id'))}/promotion`));
}

export async function sellerOrderAction(f: FormData) {
  const action = str(f, 'action') === 'ready' ? 'ready' : 'confirm';
  await run(f, () => api('POST', `/seller/orders/${encodeURIComponent(str(f, 'reference'))}/${action}`));
}

// --- admin ---
export async function reviewShop(f: FormData) {
  const action = ['approve', 'reject', 'suspend'].includes(str(f, 'action')) ? str(f, 'action') : 'approve';
  await run(f, () => api('POST', `/admin/shops/${Number(str(f, 'id'))}/${action}`, { reason: str(f, 'reason') || undefined }));
}

export async function reviewProduct(f: FormData) {
  const action = str(f, 'action') === 'reject' ? 'reject' : 'approve';
  await run(f, () => api('POST', `/admin/products/${Number(str(f, 'id'))}/${action}`, { reason: str(f, 'reason') || undefined }));
}

export async function assignCourier(f: FormData) {
  await run(f, () => api('POST', `/admin/orders/${encodeURIComponent(str(f, 'reference'))}/assign`, { courier_id: Number(str(f, 'courier_id')) }));
}

export async function cancelOrder(f: FormData) {
  await run(f, () => api('POST', `/admin/orders/${encodeURIComponent(str(f, 'reference'))}/cancel`, { reason: str(f, 'reason') }));
}

export async function createCourier(f: FormData) {
  await run(f, () => api('POST', '/admin/couriers', { name: str(f, 'name'), phone: str(f, 'phone') }));
}

export async function reconcileCash(f: FormData) {
  await run(f, () => api('POST', `/admin/deliveries/${Number(str(f, 'id'))}/reconcile`));
}

export async function reconcileCashDay(f: FormData) {
  await run(f, () => api('POST', '/admin/cash/reconcile-day', { courier_id: Number(str(f, 'courier_id')), day: str(f, 'day') }));
}

export async function moderateReview(f: FormData) {
  const action = str(f, 'action') === 'publish' ? 'publish' : 'hide';
  await run(f, () => api('POST', `/admin/reviews/${Number(str(f, 'id'))}/${action}`));
}

export async function createPayout(f: FormData) {
  await run(f, () => api('POST', '/admin/payouts', { shop_id: Number(str(f, 'shop_id')) }));
}

export async function payPayout(f: FormData) {
  const method = str(f, 'method') === 'orange_money' ? 'orange_money' : 'cash';
  await run(f, () => api('POST', `/admin/payouts/${Number(str(f, 'id'))}/pay`, { method, reference: str(f, 'reference') || null }));
}

export async function cancelPayout(f: FormData) {
  await run(f, () => api('DELETE', `/admin/payouts/${Number(str(f, 'id'))}`));
}

// --- délais de livraison par quartier ---
const minutes = (f: FormData, k: string) => Math.round(Number(str(f, k))) || 0;

export async function saveZone(f: FormData) {
  const id = str(f, 'id');
  const body = {
    ...(id ? {} : { neighborhood: str(f, 'neighborhood') }),
    min_minutes: minutes(f, 'min_minutes'), max_minutes: minutes(f, 'max_minutes'), ride_minutes: minutes(f, 'ride_minutes') || 30,
    is_active: id ? f.get('is_active') === '1' : true,
  };
  await run(f, () => api(id ? 'PATCH' : 'POST', id ? `/admin/delivery-zones/${Number(id)}` : '/admin/delivery-zones', body));
}

export async function deleteZone(f: FormData) {
  await run(f, () => api('DELETE', `/admin/delivery-zones/${Number(str(f, 'id'))}`));
}

/** Nouveau délai annoncé au client, à partir de maintenant (« 60-120 » = entre 1 et 2 h). */
export async function setOrderEta(f: FormData) {
  const [min, max] = str(f, 'window').split('-').map(Number);
  await run(f, () => api('POST', `/admin/orders/${encodeURIComponent(str(f, 'reference'))}/eta`, { min_minutes: min || 0, max_minutes: max || 0 }));
}

// --- bannières de l'accueil (promotions) ---
/** Produit : on accepte l'adresse de sa page publique (…/p/slug) ou le slug seul. */
const productSlug = (text: string) => text.split(/[?#]/)[0].replace(/\/+$/, '').split('/').pop() ?? '';

export async function saveBanner(f: FormData) {
  const id = str(f, 'id');
  const linkType = ['category', 'product', 'search'].includes(str(f, 'link_type')) ? str(f, 'link_type') : 'none';
  const linkValue = linkType === 'category' ? str(f, 'link_category') : linkType === 'product' ? productSlug(str(f, 'link_text')) : linkType === 'search' ? str(f, 'link_text') : '';
  const data = new FormData();
  for (const key of ['title', 'subtitle', 'cta', 'color', 'starts_at', 'ends_at']) data.set(key, str(f, key));
  data.set('position', String(Number(str(f, 'position')) || 0));
  data.set('is_active', f.get('is_active') ? '1' : '0');
  data.set('link_type', linkType);
  data.set('link_value', linkValue);
  if (f.get('remove_image')) data.set('remove_image', '1');
  const image = f.get('image');
  if (image instanceof File && image.size > 0) data.set('image', image);
  await run(f, () => api('POST', id ? `/admin/banners/${Number(id)}` : '/admin/banners', data));
}

export async function toggleBanner(f: FormData) {
  const data = new FormData();
  data.set('is_active', str(f, 'active') === '1' ? '1' : '0');
  await run(f, () => api('POST', `/admin/banners/${Number(str(f, 'id'))}`, data));
}

export async function deleteBanner(f: FormData) {
  await run(f, () => api('DELETE', `/admin/banners/${Number(str(f, 'id'))}`));
}

// --- catégories ---
export async function saveCategory(f: FormData) {
  const id = str(f, 'id');
  const icon = str(f, 'icon');
  const body = {
    name: { pt: str(f, 'name_pt'), kea: str(f, 'name_kea') || null, fr: str(f, 'name_fr') || null },
    parent_id: Number(str(f, 'parent_id')) || null,
    icon: icon || null,
  };
  await run(f, () => api(id ? 'PATCH' : 'POST', id ? `/admin/categories/${Number(id)}` : '/admin/categories', body));
}

export async function toggleCategory(f: FormData) {
  await run(f, () => api('PATCH', `/admin/categories/${Number(str(f, 'id'))}`, { is_active: str(f, 'active') === '1' }));
}

export async function deleteCategory(f: FormData) {
  await run(f, () => api('DELETE', `/admin/categories/${Number(str(f, 'id'))}`));
}

/** Monte ou descend une catégorie parmi ses sœurs : les positions sont renumérotées 0, 1, 2… */
export async function moveCategory(f: FormData) {
  const id = Number(str(f, 'id'));
  const step = str(f, 'dir') === 'up' ? -1 : 1;
  await run(f, async () => {
    const { data } = await api<{ data: { id: number; parent_id: number | null; position: number }[] }>('GET', '/admin/categories');
    const me = data.find((c) => c.id === id);
    if (!me) return;
    const siblings = data.filter((c) => c.parent_id === me.parent_id).sort((a, b) => a.position - b.position || a.id - b.id);
    const i = siblings.indexOf(me), j = i + step;
    if (j < 0 || j >= siblings.length) return;
    [siblings[i], siblings[j]] = [siblings[j], siblings[i]];
    for (const [position, c] of siblings.entries()) {
      if (c.position !== position) await api('PATCH', `/admin/categories/${c.id}`, { position });
    }
  });
}
