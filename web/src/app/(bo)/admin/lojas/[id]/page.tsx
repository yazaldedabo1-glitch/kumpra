import Link from 'next/link';
import { notFound } from 'next/navigation';
import { ApiError, api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb } from '@/lib/bo/i18n.ts';
import type { Page, SellerProduct, Shop } from '@/lib/bo/types.ts';
import { fcfa } from '@/lib/format.ts';
import { Badge, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { productStatus } from '@/components/bo/status.ts';

/** Admin : produits d'une boutique, et création pour le compte d'un vendeur peu à l'aise avec l'outil. */
export default async function AdminShopProductsPage({ params, searchParams }: { params: Promise<{ id: string }>; searchParams: Promise<Flash> }) {
  const user = await requireUser(['admin']);
  const [l, flash, { id }] = [await locale(), await searchParams, await params];
  let shop: Shop;
  try {
    shop = (await api<{ data: Shop }>('GET', `/admin/shops/${Number(id)}`)).data;
  } catch (e) {
    if (e instanceof ApiError && e.status === 404) notFound();
    throw e;
  }
  const { data } = await api<Page<SellerProduct>>('GET', `/admin/shops/${shop.id}/products`);
  const visible = data.filter((p) => p.status !== 'archived');
  const path = `/admin/lojas/${shop.id}`;
  return (
    <Shell user={user} locale={l} area="admin" path={path} title={`${tb(l, 'shop_products')} · ${shop.name}`} flash={flash}>
      <p><Link href="/admin/lojas?status=verified">← {tb(l, 'shops')}</Link></p>
      <p className="small muted">{tb(l, 'admin_products_hint')}</p>
      {shop.status === 'verified'
        ? <p><Link className="btn btn-primary" href={`/admin/produtos/novo?loja=${shop.id}`}>{tb(l, 'new_product')}</Link></p>
        : <p className="small">{tb(l, 'shop_not_verified_yet')}</p>}
      {visible.length === 0 ? <p className="muted">{tb(l, 'no_products')}</p> : (
        <table className="bo-table">
          <thead><tr><th>{tb(l, 'name')}</th><th>{tb(l, 'category')}</th><th>{tb(l, 'price')}</th><th>{tb(l, 'photos')}</th><th /></tr></thead>
          <tbody>
            {visible.map((p) => {
              const [label, tone] = productStatus[p.status];
              return (
                <tr key={p.id}>
                  <td><strong>{p.name}</strong><br /><Badge tone={tone}>{tb(l, label)}</Badge></td>
                  <td>{p.category?.name}</td>
                  <td>{p.price_from !== null ? fcfa(p.price_from) : '—'}</td>
                  <td>{p.images.length}/8</td>
                  <td><Link href={`/admin/produtos/${p.id}`}>{tb(l, 'edit')}</Link></td>
                </tr>
              );
            })}
          </tbody>
        </table>
      )}
    </Shell>
  );
}
