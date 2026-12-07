import { tb } from '@/lib/bo/i18n.ts';
import { attributesLabel } from '@/lib/bo/forms.ts';
import type { Category, SellerProduct } from '@/lib/bo/types.ts';
import { saveProduct } from '@/app/(bo)/actions.ts';
import { Back } from './Shell.tsx';

// Formulaire produit sans JavaScript : lignes de variantes existantes + 3 lignes vides.
export function ProductForm({ locale: l, categories, product, path }: { locale: string; categories: Category[]; product?: SellerProduct; path: string }) {
  const rows = [...(product?.variants ?? []), ...Array.from({ length: product ? 2 : 3 }, () => null)];
  return (
    <form action={saveProduct} className="bo-form bo-card">
      <Back path={path} />
      {product && <input type="hidden" name="id" value={product.id} />}
      <label>{tb(l, 'name')}<input name="name" defaultValue={product?.name} required minLength={2} maxLength={150} /></label>
      <label>{tb(l, 'category')}
        <select name="category_id" defaultValue={product?.category?.id} required>
          {categories.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}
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
        <button className="btn btn-primary" name="intent" value="review">{tb(l, 'submit_review')}</button>
        <button className="btn btn-outline" name="intent" value="draft">{tb(l, 'save_draft')}</button>
      </div>
    </form>
  );
}
