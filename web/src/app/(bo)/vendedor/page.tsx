import Link from 'next/link';
import { redirect } from 'next/navigation';
import { api, locale, requireUser } from '@/lib/bo/api.ts';
import { getMyShop } from '@/lib/bo/seller.ts';
import { tb, tl } from '@/lib/bo/i18n.ts';
import type { Page, SellerOrder, SellerProduct } from '@/lib/bo/types.ts';
import { fcfa } from '@/lib/format.ts';
import { Back, Badge, type Flash, Shell, Stat } from '@/components/bo/Shell.tsx';
import { shopStatus } from '@/components/bo/status.ts';
import { saveShop } from '../actions.ts';

export default async function SellerHome({ searchParams }: { searchParams: Promise<Flash> }) {
  const user = await requireUser();
  const [l, flash, shop] = [await locale(), await searchParams, await getMyShop()];
  const path = '/vendedor';

  if (!shop && user.role === 'admin') redirect('/admin'); // l'admin n'a pas de boutique : son espace est /admin
  if (!shop) {
    return (
      <Shell user={user} locale={l} area="seller" path={path} title={tb(l, 'shop_request_title')} flash={flash}>
        <p className="muted">{tb(l, 'shop_request_text')}</p>
        <form action={saveShop} className="bo-form bo-card narrow">
          <Back path={path} />
          <label>{tb(l, 'shop_name')}<input name="name" required minLength={2} maxLength={100} /></label>
          <label>{tb(l, 'neighborhood')}<input name="neighborhood" required placeholder="Bandim, Pluba, Cuntum…" /></label>
          <label>{tb(l, 'whatsapp')}<input name="whatsapp" type="tel" inputMode="tel" /></label>
          <label>{tb(l, 'description')}<textarea name="description" rows={3} /></label>
          <button className="btn btn-primary">{tb(l, 'send_request')}</button>
        </form>
      </Shell>
    );
  }

  const [orders, products] = await Promise.all([
    api<Page<SellerOrder>>('GET', '/seller/orders'),
    api<Page<SellerProduct>>('GET', '/seller/products'),
  ]);
  const toConfirm = orders.data.filter((o) => o.items.some((i) => i.status === 'pending')).length;
  const earned = orders.data.filter((o) => o.status === 'delivered').reduce((s, o) => s + o.net, 0);
  const [label, tone] = shopStatus[shop.status];

  return (
    <Shell user={user} locale={l} area="seller" path={path} title={shop.name} flash={flash}>
      <p><Badge tone={tone}>{tb(l, label)}</Badge> <span className="muted">{shop.neighborhood}</span></p>
      {shop.status === 'pending' && <p className="bo-flash info">{tb(l, 'shop_pending_note')}</p>}
      {shop.status_reason && <p className="bo-flash err">{tl(l, 'reason')} {shop.status_reason}</p>}
      <div className="bo-stats">
        <Stat label={tb(l, 'to_confirm')} value={toConfirm} href="/vendedor/encomendas" />
        <Stat label={tb(l, 'orders')} value={orders.data.length} href="/vendedor/encomendas" />
        <Stat label={tb(l, 'products')} value={products.data.filter((p) => p.status !== 'archived').length} href="/vendedor/produtos" />
        <Stat label={tb(l, 'earned')} value={fcfa(earned)} href="/vendedor/receitas" />
        <Stat label={tb(l, 'fav_total')} value={products.data.reduce((s, p) => s + (p.favorites_count ?? 0), 0)} href="/vendedor/favoritos" />
      </div>
      <p><Link className="btn btn-primary" href="/vendedor/produtos/novo">{tb(l, 'new_product')}</Link></p>
    </Shell>
  );
}
