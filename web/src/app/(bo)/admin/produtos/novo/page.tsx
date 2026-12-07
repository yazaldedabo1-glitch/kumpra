import Link from 'next/link';
import { api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb } from '@/lib/bo/i18n.ts';
import type { Category, Page, Shop } from '@/lib/bo/types.ts';
import { type Flash, Shell } from '@/components/bo/Shell.tsx';
import { ProductForm } from '@/components/bo/ProductForm.tsx';

/** Admin : nouveau produit pour le compte d'une boutique approuvée, choisie dans la liste. */
export default async function AdminNewProductPage({ searchParams }: { searchParams: Promise<Flash & { loja?: string }> }) {
  const user = await requireUser(['admin']);
  const [l, sp] = [await locale(), await searchParams];
  const [{ data: shops }, { data: categories }] = await Promise.all([
    api<Page<Shop>>('GET', '/admin/shops?status=verified&per_page=200'),
    api<{ data: Category[] }>('GET', '/categories'),
  ]);
  shops.sort((a, b) => a.name.localeCompare(b.name));
  const chosen = shops.find((s) => s.id === Number(sp.loja))?.id;
  const path = '/admin/produtos/novo';
  return (
    <Shell user={user} locale={l} area="admin" path={path} title={tb(l, 'new_product')} flash={sp}>
      <p className="small muted">{tb(l, 'admin_products_hint')}</p>
      {shops.length === 0
        ? <p>{tb(l, 'shop_not_verified_yet')} <Link href="/admin/lojas">{tb(l, 'shops')}</Link></p>
        : <ProductForm locale={l} categories={categories} path={path} admin={{ shopId: chosen, shops }} />}
    </Shell>
  );
}
