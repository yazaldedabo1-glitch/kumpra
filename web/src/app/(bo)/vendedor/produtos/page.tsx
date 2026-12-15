import Link from 'next/link';
import { api, locale } from '@/lib/bo/api.ts';
import { requireSeller } from '@/lib/bo/seller.ts';
import { tb } from '@/lib/bo/i18n.ts';
import type { Page, SellerProduct } from '@/lib/bo/types.ts';
import { fcfa } from '@/lib/format.ts';
import { Badge, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { productStatus } from '@/components/bo/status.ts';

export default async function ProductsPage({ searchParams }: { searchParams: Promise<Flash> }) {
  const { user } = await requireSeller();
  const [l, flash] = [await locale(), await searchParams];
  const { data } = await api<Page<SellerProduct>>('GET', '/seller/products');
  const visible = data.filter((p) => p.status !== 'archived');
  return (
    <Shell user={user} locale={l} area="seller" path="/vendedor/produtos" title={tb(l, 'products')} flash={flash}>
      <p>
        <Link className="btn btn-primary" href="/vendedor/produtos/novo">{tb(l, 'new_product')}</Link>{' '}
        <Link className="btn btn-outline" href="/vendedor/produtos/importar">{tb(l, 'import_products')}</Link>
      </p>
      {visible.length === 0 ? <p className="muted">{tb(l, 'no_products')}</p> : (
        <table className="bo-table">
          <thead><tr><th>{tb(l, 'name')}</th><th>{tb(l, 'category')}</th><th>{tb(l, 'price')}</th><th>{tb(l, 'stock')}</th><th>{tb(l, 'fav_column')}</th><th /></tr></thead>
          <tbody>
            {visible.map((p) => {
              const [label, tone] = productStatus[p.status];
              const stock = p.variants.reduce((s, v) => s + v.stock, 0);
              return (
                <tr key={p.id}>
                  <td><strong>{p.name}</strong><br /><Badge tone={tone}>{tb(l, label)}</Badge>{p.status_reason && <span className="small muted"> {p.status_reason}</span>}</td>
                  <td>{p.category?.name}</td>
                  <td>{p.price_from !== null ? fcfa(p.price_from) : '—'}</td>
                  <td>{stock > 0 ? stock : <Badge tone="red">{tb(l, 'out_of_stock')}</Badge>}</td>
                  <td>{(p.favorites_count ?? 0) > 0 ? <Link href="/vendedor/favoritos">♥ {p.favorites_count}</Link> : <span className="muted">0</span>}</td>
                  <td><Link href={`/vendedor/produtos/${p.id}`}>{tb(l, 'edit')}</Link></td>
                </tr>
              );
            })}
          </tbody>
        </table>
      )}
    </Shell>
  );
}
