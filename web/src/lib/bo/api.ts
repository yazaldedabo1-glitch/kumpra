// Client de l'API Laravel côté serveur (jamais exposé au navigateur).
// Sans API_URL, les appels vont vers la fausse API de démonstration.
import 'server-only';
import { cookies } from 'next/headers';
import { redirect } from 'next/navigation';
import { DemoApiError, demoCall } from './demo-api.ts';
import type { User } from './types.ts';
import { apiBaseUrl } from '../api-url.ts';

const apiUrl = apiBaseUrl(process.env.API_URL);
export const demoMode = apiUrl === '';
export const TOKEN_COOKIE = 'kumpra_token';
export const LOCALE_COOKIE = 'kumpra_locale';
/** Mot de passe provisoire donné par l'admin : montré une fois, jamais dans l'adresse. */
export const TEMP_PASSWORD_COOKIE = 'kumpra_tmp_pw';

/** Lit le mot de passe provisoire qui vient d'être créé (cookie de 2 min, page admin seulement). */
export async function tempPassword(): Promise<{ who: string; password: string } | null> {
  try {
    const raw = (await cookies()).get(TEMP_PASSWORD_COOKIE)?.value;
    return raw ? JSON.parse(raw) : null;
  } catch {
    return null;
  }
}

export class ApiError extends Error {
  constructor(public status: number, message: string, public errors: Record<string, string[]> = {}) { super(message); }
  /** Premier message lisible (erreur de validation ou message général). */
  get firstMessage(): string {
    return Object.values(this.errors)[0]?.[0] ?? this.message;
  }
}

async function token(): Promise<string | undefined> {
  return (await cookies()).get(TOKEN_COOKIE)?.value;
}

export async function locale(): Promise<string> {
  return (await cookies()).get(LOCALE_COOKIE)?.value ?? 'pt';
}

export async function api<T>(method: string, path: string, body?: Record<string, unknown> | FormData, opts: { auth?: boolean } = {}): Promise<T> {
  const bearer = opts.auth === false ? undefined : await token();
  if (demoMode) {
    // Sécurité : la fausse API accepte le code 123456 pour tout le monde, y compris l'admin.
    // En production, elle ne fonctionne que si DEMO_MODE=1 est posé volontairement.
    if (process.env.NODE_ENV === 'production' && process.env.DEMO_MODE !== '1') {
      throw new Error('API_URL manquant : définir API_URL (ou DEMO_MODE=1 pour une démonstration).');
    }
    try {
      return demoCall(method, path, body instanceof FormData ? Object.fromEntries(body) : body, bearer) as T;
    } catch (e) {
      if (e instanceof DemoApiError) throw new ApiError(e.status, e.message, e.errors);
      throw e;
    }
  }
  const headers: Record<string, string> = { Accept: 'application/json', 'Accept-Language': await locale() };
  if (bearer) headers.Authorization = `Bearer ${bearer}`;
  if (body && !(body instanceof FormData)) headers['Content-Type'] = 'application/json';
  const res = await fetch(`${apiUrl}${path}`, {
    method,
    headers,
    body: body instanceof FormData ? body : body ? JSON.stringify(body) : undefined,
    cache: 'no-store',
  });
  if (res.status === 204) return null as T;
  const json = await res.json().catch(() => ({}));
  if (!res.ok) throw new ApiError(res.status, json.message ?? `HTTP ${res.status}`, json.errors ?? {});
  return json as T;
}

/**
 * Appel brut : renvoie le code et le JSON sans lever d'erreur (réponses 422 riches, comme l'import de produits).
 * Null en démonstration (pas d'API).
 */
export async function apiRaw<T>(method: string, path: string, body?: FormData): Promise<{ status: number; json: T } | null> {
  if (demoMode) return null;
  const headers: Record<string, string> = { Accept: 'application/json', 'Accept-Language': await locale() };
  const bearer = await token();
  if (bearer) headers.Authorization = `Bearer ${bearer}`;
  const res = await fetch(`${apiUrl}${path}`, { method, headers, body, cache: 'no-store' });
  return { status: res.status, json: (await res.json().catch(() => ({}))) as T };
}

/** Fichier renvoyé par l'API (modèle CSV…) ; null en démonstration. */
export async function apiFile(path: string): Promise<Response | null> {
  if (demoMode) return null;
  const bearer = await token();
  return fetch(`${apiUrl}${path}`, { headers: bearer ? { Authorization: `Bearer ${bearer}` } : {}, cache: 'no-store' });
}

/** Utilisateur connecté, ou redirection vers la page de connexion. */
export async function requireUser(roles?: User['role'][]): Promise<User> {
  if (!(await token())) redirect('/entrar');
  try {
    const { data } = await api<{ data: User }>('GET', '/me');
    if (roles && !roles.includes(data.role)) redirect('/entrar?erro=role');
    return data;
  } catch (e) {
    if (e instanceof ApiError && e.status === 401) redirect('/entrar');
    throw e;
  }
}
