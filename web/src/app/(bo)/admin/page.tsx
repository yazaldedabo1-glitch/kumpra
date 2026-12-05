import { api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb } from '@/lib/bo/i18n.ts';
import type { AdminOrder, CashDelivery, Page, SellerProduct, Shop } from '@/lib/bo/types.ts';
import { fcfa } from '@/lib/format.ts';
import { type Flash, Shell, Stat } from '@/components/bo/Shell.tsx';

export default async function AdminHome({ searchParams }: { searchParams: Promise<Flash> }) {
  const user = await requireUser(['admin']);
  const [l, flash] = [await locale(), await searchParams];
  const [shops, products, orders, cash] = await Promise.all([
    api<Page<Shop>>('GET', '/admin/shops?status=pending'),
    api<Page<SellerProduct>>('GET', '/admin/products?status=pending_review'),
    api<Page<AdminOrder>>('GET', '/admin/orders?status=confirmed'),
    api<Page<CashDelivery>>('GET', '/admin/deliveries/pending-cash'),
  ]);
  const total = (p: Page<unknown>) => p.meta?.total ?? p.data.length;
  return (
    <Shell user={user} locale={l} area="admin" path="/admin" title={tb(l, 'overview')} flash={flash}>
      <div className="bo-stats">
        <Stat label={tb(l, 'pending_shops')} value={total(shops)} href="/admin/lojas" />
        <Stat label={tb(l, 'pending_products')} value={total(products)} href="/admin/produtos" />
        <Stat label={tb(l, 'orders_to_assign')} value={total(orders)} href="/admin/encomendas?status=confirmed" />
        <Stat label={tb(l, 'cash_pending')} value={fcfa(cash.data.reduce((s, d) => s + (d.cash_collected ?? 0), 0))} href="/admin/caixa" />
      </div>
    </Shell>
  );
}
