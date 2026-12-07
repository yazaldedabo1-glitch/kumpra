import { notFound } from 'next/navigation';
import { ApiError, api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb, tl } from '@/lib/bo/i18n.ts';
import type { Category, SellerProduct } from '@/lib/bo/types.ts';
import { Back, Badge, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { ProductForm } from '@/components/bo/ProductForm.tsx';
import { productStatus } from '@/components/bo/status.ts';
import { archiveProduct, uploadImage } from '../../../actions.ts';

export default async function EditProductPage({ params, searchParams }: { params: Promise<{ id: string }>; searchParams: Promise<Flash> }) {
  const user = await requireUser();
  const [l, flash, { id }] = [await locale(), await searchParams, await params];
  let product: SellerProduct;
  try {
    product = (await api<{ data: SellerProduct }>('GET', `/seller/products/${Number(id)}`)).data;
  } catch (e) {
    if (e instanceof ApiError && e.status === 404) notFound();
    throw e;
  }
  const { data: categories } = await api<{ data: Category[] }>('GET', '/categories');
  const path = `/vendedor/produtos/${product.id}`;
  const [label, tone] = productStatus[product.status];

  return (
    <Shell user={user} locale={l} area="seller" path={path} title={product.name} flash={flash}>
      <p><Badge tone={tone}>{tb(l, label)}</Badge>{product.status_reason && <span className="muted"> {tl(l, 'reason')} {product.status_reason}</span>}</p>
      <section className="bo-card" id="fotos">
        <h2>{tb(l, 'photos')} ({product.images.length}/8)</h2>
        <p className="small muted">{tb(l, 'photos_note')}</p>
        <div className="bo-photos">
          {product.images.length === 0 && <p className="bo-photos-empty">{tb(l, 'photos_none')}</p>}
          {product.images.map((img) => (
            // eslint-disable-next-line @next/next/no-img-element
            <img key={img.id} src={img.thumb_url} alt="" width={120} height={120} />
          ))}
        </div>
        {product.images.length < 8 && <form action={uploadImage} className="bo-inline">
          <Back path={path} />
          <input type="hidden" name="id" value={product.id} />
          <input type="file" name="image" accept="image/jpeg,image/png,image/webp" multiple required />
          <button className="btn btn-primary">{tb(l, 'upload')}</button>
        </form>}
      </section>
      <ProductForm locale={l} categories={categories} product={product} path={path} />
      <form action={archiveProduct} className="bo-inline">
        <input type="hidden" name="_back" value="/vendedor/produtos" />
        <input type="hidden" name="id" value={product.id} />
        <button className="bo-link danger">{tb(l, 'archive')}</button>
      </form>
    </Shell>
  );
}
