import Link from 'next/link';
import { notFound } from 'next/navigation';
import { ApiError, api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb, tl } from '@/lib/bo/i18n.ts';
import type { Category, SellerProduct } from '@/lib/bo/types.ts';
import { Badge, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { ProductForm, ProductPhotos } from '@/components/bo/ProductForm.tsx';
import { productStatus } from '@/components/bo/status.ts';

/** Admin : fiche d'un produit modifiée pour le compte de sa boutique (photos en tête). */
export default async function AdminEditProductPage({ params, searchParams }: { params: Promise<{ id: string }>; searchParams: Promise<Flash> }) {
  const user = await requireUser(['admin']);
  const [l, flash, { id }] = [await locale(), await searchParams, await params];
  let product: SellerProduct & { shop_id?: number; shop?: { id: number; name: string } };
  try {
    product = (await api<{ data: typeof product }>('GET', `/admin/products/${Number(id)}`)).data;
  } catch (e) {
    if (e instanceof ApiError && e.status === 404) notFound();
    throw e;
  }
  const shopId = product.shop?.id ?? product.shop_id ?? 0;
  const { data: categories } = await api<{ data: Category[] }>('GET', '/categories');
  const path = `/admin/produtos/${product.id}`;
  const [label, tone] = productStatus[product.status];
  const admin = { shopId };

  return (
    <Shell user={user} locale={l} area="admin" path={path} title={product.name} flash={flash}>
      {shopId > 0 && <p><Link href={`/admin/produtos?loja=${shopId}`}>← {tb(l, 'shop_products')}{product.shop?.name ? ` · ${product.shop.name}` : ''}</Link></p>}
      <p><Badge tone={tone}>{tb(l, label)}</Badge>{product.status_reason && <span className="muted"> {tl(l, 'reason')} {product.status_reason}</span>}</p>
      <ProductPhotos locale={l} product={product} path={path} admin={admin} />
      <ProductForm locale={l} categories={categories} product={product} path={path} admin={admin} />
    </Shell>
  );
}
