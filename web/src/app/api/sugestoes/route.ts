// Suggestions du visiteur pour la section « Escolhidos para si » (appelée par le navigateur).
// Passe par la vitrine pour lire le cookie du visiteur et garder l'adresse de l'API côté serveur.
import { type NextRequest, NextResponse } from 'next/server';
import { forgetVisitor, getRecommendations } from '@/lib/catalog.ts';
import { isLocale } from '@/lib/i18n.ts';
import { VISITOR_COOKIE, isVisitorId, readConsent } from '@/lib/visitor.ts';

export const dynamic = 'force-dynamic';

function visitorOf(request: NextRequest): string | null {
  if (readConsent(request.headers.get('cookie')) !== 'yes') return null;
  const id = request.cookies.get(VISITOR_COOKIE)?.value;
  return isVisitorId(id) ? id : null;
}

export async function GET(request: NextRequest) {
  const param = request.nextUrl.searchParams.get('locale') ?? 'pt';
  const locale = isLocale(param) ? param : 'pt';
  const visitor = visitorOf(request);
  try {
    const products = await getRecommendations(locale, visitor, 12);
    return NextResponse.json({ personalized: visitor !== null, data: products }, { headers: { 'Cache-Control': 'private, no-store' } });
  } catch {
    return NextResponse.json({ personalized: false, data: [] }, { status: 502 });
  }
}

/** Cookies refusés après coup : l'historique de ce navigateur est effacé sur le serveur. */
export async function DELETE(request: NextRequest) {
  const id = request.cookies.get(VISITOR_COOKIE)?.value;
  if (isVisitorId(id)) await forgetVisitor(id).catch(() => {});
  const res = new NextResponse(null, { status: 204 });
  res.cookies.delete(VISITOR_COOKIE);
  return res;
}
