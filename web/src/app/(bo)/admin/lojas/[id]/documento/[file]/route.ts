// Fichier du dossier d'identité (recto, verso, selfie vidéo, contrat PDF) : relayé depuis l'API pour l'admin connecté.
// Le jeton reste côté serveur ; la vidéo accepte les requêtes partielles (lecture sur iPhone).
import { cookies } from 'next/headers';
import { TOKEN_COOKIE, demoMode } from '@/lib/bo/api.ts';
import { apiBaseUrl } from '@/lib/api-url.ts';

const FILES = ['front', 'back', 'selfie', 'contrato']; // contrato : copie PDF du contrat accepté

/** Image de démonstration (pas de vrais documents sans API). */
const DEMO_SVG = '<svg xmlns="http://www.w3.org/2000/svg" width="480" height="300"><rect width="100%" height="100%" fill="#e8eef3"/><text x="50%" y="50%" text-anchor="middle" font-family="sans-serif" font-size="22" fill="#56626d">Documento (demonstração)</text></svg>';

export async function GET(req: Request, { params }: { params: Promise<{ id: string; file: string }> }) {
  const { id, file } = await params;
  if (!FILES.includes(file) || !/^\d+$/.test(id)) return new Response('Not found', { status: 404 });
  if (demoMode) {
    return file === 'selfie' || file === 'contrato'
      ? new Response('Not found', { status: 404 })
      : new Response(DEMO_SVG, { headers: { 'Content-Type': 'image/svg+xml', 'Cache-Control': 'private, no-store' } });
  }
  const token = (await cookies()).get(TOKEN_COOKIE)?.value;
  if (!token) return new Response('Unauthorized', { status: 401 });

  const headers: Record<string, string> = { Authorization: `Bearer ${token}`, Accept: '*/*' };
  const range = req.headers.get('range');
  if (range) headers.Range = range;
  // l'API vérifie le rôle admin (403 sinon)
  const url = file === 'contrato' ? `/admin/shops/${id}/contract` : `/admin/shops/${id}/identity/${file}`;
  const res = await fetch(`${apiBaseUrl(process.env.API_URL)}${url}`, { headers, cache: 'no-store' });
  if (!res.ok && res.status !== 206) return new Response(null, { status: res.status });

  const out = new Headers({ 'Cache-Control': 'private, no-store', 'X-Content-Type-Options': 'nosniff' });
  for (const h of ['content-type', 'content-length', 'content-range', 'accept-ranges', 'content-disposition']) {
    const v = res.headers.get(h);
    if (v) out.set(h, v);
  }
  return new Response(res.body, { status: res.status, headers: out });
}
