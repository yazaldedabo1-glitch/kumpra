// Copie PDF du contrat accepté par le vendeur connecté : relayée depuis l'API (le jeton reste côté serveur).
import { cookies } from 'next/headers';
import { TOKEN_COOKIE, demoMode } from '@/lib/bo/api.ts';
import { apiBaseUrl } from '@/lib/api-url.ts';

export async function GET() {
  if (demoMode) return new Response('Demonstração: sem servidor, não há cópia PDF.', { status: 404, headers: { 'Content-Type': 'text/plain; charset=utf-8' } });
  const token = (await cookies()).get(TOKEN_COOKIE)?.value;
  if (!token) return new Response('Unauthorized', { status: 401 });
  const res = await fetch(`${apiBaseUrl(process.env.API_URL)}/seller/contract/copy`, { headers: { Authorization: `Bearer ${token}`, Accept: 'application/pdf' }, cache: 'no-store' });
  if (!res.ok) return new Response(null, { status: res.status });
  const out = new Headers({ 'Cache-Control': 'private, no-store', 'X-Content-Type-Options': 'nosniff' });
  for (const h of ['content-type', 'content-length', 'content-disposition']) {
    const v = res.headers.get(h);
    if (v) out.set(h, v);
  }
  return new Response(res.body, { status: 200, headers: out });
}
