import Link from 'next/link';
import { api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb } from '@/lib/bo/i18n.ts';
import type { Banner, Category } from '@/lib/bo/types.ts';
import { Back, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { deleteBanner, saveBanner, toggleBanner } from '../../actions.ts';

const PATH = '/admin/promocoes';
const day = (iso: string | null) => (iso ? iso.slice(0, 10) : '');

/** État affiché : active, désactivée, programmée (pas encore commencée) ou terminée. */
function state(b: Banner): [string, 'promo_active' | 'promo_inactive' | 'promo_scheduled' | 'promo_expired'] {
  const now = Date.now();
  if (!b.is_active) return ['grey', 'promo_inactive'];
  if (b.starts_at && new Date(b.starts_at).getTime() > now) return ['blue', 'promo_scheduled'];
  if (b.ends_at && new Date(b.ends_at).getTime() < now) return ['red', 'promo_expired'];
  return ['green', 'promo_active'];
}

/** Aperçu proche du rendu dans l'application client. */
function Preview({ b }: { b: Pick<Banner, 'title' | 'subtitle' | 'cta' | 'color' | 'image_url'> }) {
  return (
    <div className="bo-promo" style={{ backgroundColor: b.color, backgroundImage: b.image_url ? `linear-gradient(90deg, rgba(0,0,0,.55), rgba(0,0,0,.05)), url(${b.image_url})` : undefined }}>
      <strong>{b.title}</strong>
      {b.subtitle && <span>{b.subtitle}</span>}
      {b.cta && <em>{b.cta}</em>}
    </div>
  );
}

/** Admin : bannières publicitaires du carrousel de l'accueil (app client). */
export default async function AdminPromotionsPage({ searchParams }: { searchParams: Promise<Flash & { editar?: string }> }) {
  const user = await requireUser(['admin']);
  const [l, sp] = [await locale(), await searchParams];
  const [{ data: banners }, { data: tree }] = await Promise.all([
    api<{ data: Banner[] }>('GET', '/admin/banners'),
    api<{ data: Category[] }>('GET', '/categories'),
  ]);
  const categories = tree.flatMap((c) => [c, ...(c.children ?? []).map((child) => ({ ...child, name: `${c.name} › ${child.name}` }))]);
  const editing = banners.find((b) => b.id === Number(sp.editar));
  const linkName = (b: Banner) =>
    b.link_type === 'category' ? `${tb(l, 'promo_link_category')} : ${categories.find((c) => c.slug === b.link_value)?.name ?? b.link_value}`
      : b.link_type === 'product' ? `${tb(l, 'promo_link_product')} : ${b.link_value}`
        : b.link_type === 'search' ? `${tb(l, 'promo_link_search')} : « ${b.link_value} »` : tb(l, 'promo_link_none');

  return (
    <Shell user={user} locale={l} area="admin" path={PATH} title={tb(l, 'promo_title')} flash={sp}>
      <p className="small muted">{tb(l, 'promo_hint')}</p>
      <p className="small muted">{tb(l, 'promo_seller_hint')}</p>
      {banners.length === 0 && <p className="muted">{tb(l, 'promo_none')}</p>}
      <div className="bo-promo-list">
        {banners.map((b) => {
          const [color, label] = state(b);
          return (
            <article key={b.id} className="bo-card" style={b.is_active ? undefined : { opacity: 0.65 }}>
              <Preview b={b} />
              <p className="row small">
                <span><span className={`bo-badge ${color}`}>{tb(l, label)}</span>{b.source === 'seller' && <> <span className="bo-badge yellow">{tb(l, 'promo_from_seller')}</span></>} {linkName(b)}</span>
                <span className="muted">#{b.position}{b.starts_at || b.ends_at ? ` · ${day(b.starts_at) || '…'} → ${day(b.ends_at) || '…'}` : ''}</span>
              </p>
              <div className="bo-inline">
                {b.source !== 'seller' && <Link className="btn btn-outline btn-sm" href={`${PATH}?editar=${b.id}#form`}>{tb(l, 'edit')}</Link>}
                <form action={toggleBanner}>
                  <Back path={PATH} />
                  <input type="hidden" name="id" value={b.id} />
                  <input type="hidden" name="active" value={b.is_active ? '0' : '1'} />
                  <button className="btn btn-outline btn-sm">{tb(l, b.is_active ? 'promo_deactivate' : 'promo_activate')}</button>
                </form>
                <form action={deleteBanner}>
                  <Back path={PATH} />
                  <input type="hidden" name="id" value={b.id} />
                  <button className="btn btn-outline btn-sm">{tb(l, 'promo_delete')}</button>
                </form>
              </div>
            </article>
          );
        })}
      </div>

      <h2 id="form">{tb(l, editing ? 'promo_edit' : 'promo_new')}</h2>
      {editing && <p><Link href={`${PATH}#form`} className="small">{tb(l, 'promo_cancel_edit')}</Link></p>}
      <form key={editing?.id ?? 'new'} action={saveBanner} className="bo-form bo-card narrow">
        <Back path={editing ? `${PATH}?editar=${editing.id}` : PATH} />
        <input type="hidden" name="_done" value={PATH} />
        {editing && <input type="hidden" name="id" value={editing.id} />}
        <label>{tb(l, 'promo_title_field')}<input name="title" defaultValue={editing?.title} required minLength={2} maxLength={80} /></label>
        <label>{tb(l, 'promo_subtitle')}<input name="subtitle" defaultValue={editing?.subtitle ?? ''} maxLength={140} /></label>
        <div className="bo-inline">
          <label>{tb(l, 'promo_cta')}<input name="cta" defaultValue={editing?.cta ?? ''} maxLength={30} /></label>
          <label>{tb(l, 'promo_color')}<input type="color" name="color" defaultValue={editing?.color ?? '#0F6B4F'} /></label>
        </div>
        <label>{tb(l, 'promo_image')}<input type="file" name="image" accept="image/jpeg,image/png,image/webp" /></label>
        {editing?.image_url && <label className="bo-check"><input type="checkbox" name="remove_image" value="1" /> {tb(l, 'promo_remove_image')}</label>}
        <fieldset>
          <legend>{tb(l, 'promo_link')}</legend>
          <div className="bo-form">
            <select name="link_type" defaultValue={editing?.link_type ?? 'category'}>
              {(['none', 'category', 'product', 'search'] as const).map((t) => <option key={t} value={t}>{tb(l, `promo_link_${t}`)}</option>)}
            </select>
            <label>{tb(l, 'category')}
              <select name="link_category" defaultValue={editing?.link_type === 'category' ? editing.link_value ?? '' : ''}>
                <option value="">—</option>
                {categories.map((c) => <option key={c.id} value={c.slug}>{c.name}</option>)}
              </select>
            </label>
            <label>{tb(l, 'promo_link_text')}
              <input name="link_text" defaultValue={editing && editing.link_type !== 'category' ? editing.link_value ?? '' : ''} maxLength={300} />
              <span className="small muted">{tb(l, 'promo_link_text_hint')}</span>
            </label>
          </div>
        </fieldset>
        <div className="bo-inline">
          <label>{tb(l, 'promo_starts')}<input type="date" name="starts_at" defaultValue={day(editing?.starts_at ?? null)} /></label>
          <label>{tb(l, 'promo_ends')}<input type="date" name="ends_at" defaultValue={day(editing?.ends_at ?? null)} /></label>
        </div>
        <p className="small muted">{tb(l, 'promo_dates_hint')}</p>
        <div className="bo-inline">
          <label>{tb(l, 'promo_position')}<input type="number" name="position" min={0} max={1000} defaultValue={editing?.position ?? banners.length} /></label>
          <label className="bo-check"><input type="checkbox" name="is_active" value="1" defaultChecked={editing?.is_active ?? true} /> {tb(l, 'promo_active')}</label>
        </div>
        <div className="bo-actions"><button className="btn btn-primary">{tb(l, 'promo_save')}</button></div>
      </form>
    </Shell>
  );
}
