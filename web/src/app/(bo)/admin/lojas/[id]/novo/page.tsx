import Link from 'next/link';
import { notFound } from 'next/navigation';
import { ApiError, api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb } from '@/lib/bo/i18n.ts';
import type { Category, Shop } from '@/lib/bo/types.ts';
import { type Flash, Shell } from '@/components/bo/Shell.tsx';
import { ProductForm } from '@/components/bo/ProductForm.tsx';

/** Admin : nouveau produit pour le compte d'une boutique (même formulaire que le vendeur, avec photos). */
export default async function AdminNewProductPage({ params, searchParams }: { params: Promise<{ id: string }>; searchParams: Promise<Flash> }) {
  const user = await requireUser(['admin']);
  const [l, flash, { id }] = [await locale(), await searchParams, await params];
  let shop: Shop;
  try {
    shop = (await api<{ data: Shop }>('GET', `/admin/shops/${Number(id)}`)).data;
  } catch (e) {
    if (e instanceof ApiError && e.status === 404) notFound();
    throw e;
  }
  const { data: categories } = await api<{ data: Category[] }>('GET', '/categories');
  const path = `/admin/lojas/${shop.id}/novo`;
  return (
    <Shell user={user} locale={l} area="admin" path={path} title={`${tb(l, 'new_product')} · ${shop.name}`} flash={flash}>
      <p><Link href={`/admin/lojas/${shop.id}`}>← {tb(l, 'shop_products')}</Link></p>
      <p className="small muted">{tb(l, 'admin_products_hint')}</p>
      <ProductForm locale={l} categories={categories} path={path} admin={{ shopId: shop.id }} />
    </Shell>
  );
}
