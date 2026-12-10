import { tb } from '@/lib/bo/i18n.ts';
import { attributesLabel } from '@/lib/bo/forms.ts';
import type { Category, SellerProduct } from '@/lib/bo/types.ts';
import { saveProduct, uploadImage } from '@/app/(bo)/actions.ts';
import { Back } from './Shell.tsx';

/** Produit saisi par l'admin pour le compte d'une boutique : publié sans passer par la vérification. */
export type AdminScope = { shopId?: number; shops?: { id: number; name: string }[] };

function ScopeFields({ admin }: { admin?: AdminScope }) {
  if (!admin) return null;
  return <><input type="hidden" name="_scope" value="admin" />{admin.shopId && !admin.shops ? <input type="hidden" name="shop_id" value={admin.shopId} /> : null}</>;
}

// Formulaire produit sans JavaScript : lignes de variantes existantes + 3 lignes vides.
export function ProductForm({ locale: l, categories, product, path, admin }: { locale: string; categories: Category[]; product?: SellerProduct; path: string; admin?: AdminScope }) {
  const rows = [...(product?.variants ?? []), ...Array.from({ length: product ? 2 : 3 }, () => null)];
  return (
    <form action={saveProduct} className="bo-form bo-card">
      <Back path={path} />
      <ScopeFields admin={admin} />
      {product && <input type="hidden" name="id" value={product.id} />}
      {admin?.shops && !product && (
        <label>{tb(l, 'shop')}
          <select name="shop_id" defaultValue={admin.shopId ?? ''} required>
            <option value="" disabled>{tb(l, 'choose_shop')}</option>
            {admin.shops.map((s) => <option key={s.id} value={s.id}>{s.name}</option>)}
          </select>
        </label>
      )}
      <label>{tb(l, 'name')}<input name="name" defaultValue={product?.name} required minLength={2} maxLength={150} /></label>
      <label>{tb(l, 'category')}
        <select name="category_id" defaultValue={product?.category?.id} required>
          {categories.map((c) => c.children?.length
            ? <optgroup key={c.id} label={c.name}><option value={c.id}>{c.name}</option>{c.children.map((x) => <option key={x.id} value={x.id}>{x.name}</option>)}</optgroup>
            : <option key={c.id} value={c.id}>{c.name}</option>)}
        </select>
      </label>
      <label>{tb(l, 'description')}<textarea name="description" rows={4} defaultValue={product?.description ?? ''} maxLength={5000} /></label>
      <fieldset>
        <legend>{tb(l, 'variants')}</legend>
        <p className="small muted">{tb(l, 'variant_hint')}</p>
        <div className="bo-variants">
          <span>{tb(l, 'variant')}</span><span>{tb(l, 'price')}</span><span>{tb(l, 'old_price')}</span><span>{tb(l, 'stock')}</span>
          {rows.map((v, i) => (
            <div className="bo-variant-row" key={v?.id ?? `new-${i}`}>
              <input type="hidden" name="variant_id" value={v?.id ?? ''} />
              <input name="variant_label" defaultValue={v ? attributesLabel(v.attributes) : ''} aria-label={tb(l, 'variant')} />
              <input name="variant_price" inputMode="numeric" defaultValue={v?.price ?? ''} required={i === 0} aria-label={tb(l, 'price')} />
              <input name="variant_compare" inputMode="numeric" defaultValue={v?.compare_at_price ?? ''} aria-label={tb(l, 'old_price')} />
              <input name="variant_stock" type="number" min={0} defaultValue={v?.stock ?? ''} aria-label={tb(l, 'stock')} />
            </div>
          ))}
        </div>
      </fieldset>
      {!product && (
        <fieldset id="fotos">
          <legend>{tb(l, 'photos')}</legend>
          <p className="small muted">{tb(l, 'photos_note')}</p>
          <input type="file" name="photos" accept="image/jpeg,image/png,image/webp" multiple />
        </fieldset>
      )}
      <div className="bo-actions">
        <button className="btn btn-primary" name="intent" value="review">{tb(l, admin ? 'publish_product' : 'submit_review')}</button>
        <button className="btn btn-outline" name="intent" value="draft">{tb(l, 'save_draft')}</button>
      </div>
    </form>
  );
}

/** Section « Fotos » d'une fiche produit : photos actuelles et envoi de nouvelles (8 au plus). */
export function ProductPhotos({ locale: l, product, path, admin }: { locale: string; product: SellerProduct; path: string; admin?: AdminScope }) {
  return (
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
        <ScopeFields admin={admin} />
        <input type="hidden" name="id" value={product.id} />
        <input type="file" name="image" accept="image/jpeg,image/png,image/webp" multiple required />
        <button className="btn btn-primary">{tb(l, 'upload')}</button>
      </form>}
    </section>
  );
}
