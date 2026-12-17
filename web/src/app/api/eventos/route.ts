// Produit vu sur la vitrine, envoyé par le navigateur si le visiteur a accepté les cookies.
import { type NextRequest, NextResponse } from 'next/server';
import { sendEvents } from '@/lib/catalog.ts';
import { VISITOR_COOKIE, isVisitorId, readConsent } from '@/lib/visitor.ts';

export const dynamic = 'force-dynamic';

export async function POST(request: NextRequest) {
  const visitor = request.cookies.get(VISITOR_COOKIE)?.value;
  if (readConsent(request.headers.get('cookie')) !== 'yes' || !isVisitorId(visitor)) return new NextResponse(null, { status: 204 });
  const body = (await request.json().catch(() => null)) as { productId?: unknown } | null;
  const productId = Number(body?.productId);
  if (Number.isInteger(productId) && productId > 0) {
    await sendEvents(visitor, [{ type: 'view', product_id: productId }]).catch(() => {});
  }
  return new NextResponse(null, { status: 204 });
}
