import Link from 'next/link';
import { api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb, tf } from '@/lib/bo/i18n.ts';
import type { AdminCategory } from '@/lib/bo/types.ts';
import { Back, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { CATEGORY_ICONS, Icon } from '@/components/Icon.tsx';
import { deleteCategory, moveCategory, saveCategory, toggleCategory } from '../../actions.ts';

const PATH = '/admin/categorias';
const byOrder = (a: AdminCategory, b: AdminCategory) => a.position - b.position || a.id - b.id;

/** Admin : menu des catégories (deux niveaux), affiché dans l'app client et sur le site. */
export default async function AdminCategoriesPage({ searchParams }: { searchParams: Promise<Flash & { editar?: string; dentro?: string }> }) {
  const user = await requireUser(['admin']);
  const [l, sp] = [await locale(), await searchParams];
  const { data } = await api<{ data: AdminCategory[] }>('GET', '/admin/categories');
  const top = data.filter((c) => c.parent_id === null).sort(byOrder);
  const childrenOf = (id: number) => data.filter((c) => c.parent_id === id).sort(byOrder);
  const editing = data.find((c) => c.id === Number(sp.editar));
  const parentFor = editing ? editing.parent_id : Number(sp.dentro) || null;
  const canMoveUnder = !editing || childrenOf(editing.id).length === 0;

  const Row = ({ c, siblings, sub, parentIcon }: { c: AdminCategory; siblings: AdminCategory[]; sub?: boolean; parentIcon?: string | null }) => {
    const i = siblings.indexOf(c);
    const kids = sub ? [] : childrenOf(c.id);
    const empty = kids.length === 0 && !c.products_count;
    return (
      <div className={`bo-cat ${sub ? 'sub' : ''}`} style={c.is_active ? undefined : { opacity: 0.55 }}>
        <span className="bo-cat-icon"><Icon name={(sub ? c.icon ?? parentIcon : c.icon) ?? 'outros'} size={sub ? 18 : 22} /></span>
        <div className="bo-cat-name">
          <strong>{c.names.pt ?? c.name}</strong>
          <span className="small muted">{[c.names.kea, c.names.fr].filter(Boolean).join(' · ') || '—'}</span>
          <span className="small muted">
            {tf(l, 'cat_products', { n: c.products_count ?? 0 })}{!sub && ` · ${tf(l, 'cat_sub_count', { n: kids.length })}`}
            {!c.is_active && <> · <span className="bo-badge grey">{tb(l, 'promo_inactive')}</span></>}
          </span>
        </div>
        <div className="bo-inline">
          <form action={moveCategory}><Back path={PATH} /><input type="hidden" name="id" value={c.id} /><input type="hidden" name="dir" value="up" />
            <button className="btn btn-outline btn-sm" disabled={i === 0} title={tb(l, 'cat_up')} aria-label={tb(l, 'cat_up')}>↑</button></form>
          <form action={moveCategory}><Back path={PATH} /><input type="hidden" name="id" value={c.id} /><input type="hidden" name="dir" value="down" />
            <button className="btn btn-outline btn-sm" disabled={i === siblings.length - 1} title={tb(l, 'cat_down')} aria-label={tb(l, 'cat_down')}>↓</button></form>
          <Link className="btn btn-outline btn-sm" href={`${PATH}?editar=${c.id}#form`}>{tb(l, 'edit')}</Link>
          <form action={toggleCategory}><Back path={PATH} /><input type="hidden" name="id" value={c.id} /><input type="hidden" name="active" value={c.is_active ? '0' : '1'} />
            <button className="btn btn-outline btn-sm">{tb(l, c.is_active ? 'promo_deactivate' : 'promo_activate')}</button></form>
          {empty && (
            <form action={deleteCategory}><Back path={PATH} /><input type="hidden" name="id" value={c.id} />
              <button className="btn btn-outline btn-sm">{tb(l, 'promo_delete')}</button></form>
          )}
        </div>
      </div>
    );
  };

  return (
    <Shell user={user} locale={l} area="admin" path={PATH} title={tb(l, 'cat_title')} flash={sp}>
      <p className="small muted">{tb(l, 'cat_hint')} {tb(l, 'cat_delete_hint')}</p>
      <p><Link className="btn btn-primary btn-sm" href={`${PATH}#form`}>{tb(l, 'cat_new')}</Link></p>
      <div className="bo-list">
        {top.map((c) => (
          <article key={c.id} className="bo-card">
            <Row c={c} siblings={top} />
            {childrenOf(c.id).map((child, _, kids) => <Row key={child.id} c={child} siblings={kids} sub parentIcon={c.icon} />)}
            <p className="bo-cat-add"><Link className="small" href={`${PATH}?dentro=${c.id}#form`}>{tb(l, 'cat_add_sub')}</Link></p>
          </article>
        ))}
      </div>

      <h2 id="form">{tb(l, editing ? 'cat_edit' : 'cat_new')}</h2>
      {editing && <p><Link href={`${PATH}#form`} className="small">{tb(l, 'cat_new')}</Link></p>}
      <form key={`${editing?.id ?? 'new'}-${parentFor ?? 0}`} action={saveCategory} className="bo-form bo-card narrow">
        <Back path={editing ? `${PATH}?editar=${editing.id}` : PATH} />
        <input type="hidden" name="_done" value={PATH} />
        {editing && <input type="hidden" name="id" value={editing.id} />}
        <label>{tb(l, 'cat_name_pt')}<input name="name_pt" defaultValue={editing?.names.pt ?? ''} required minLength={2} maxLength={100} /></label>
        <label>{tb(l, 'cat_name_kea')}<input name="name_kea" defaultValue={editing?.names.kea ?? ''} maxLength={100} /></label>
        <label>{tb(l, 'cat_name_fr')}<input name="name_fr" defaultValue={editing?.names.fr ?? ''} maxLength={100} /></label>
        <label>{tb(l, 'cat_parent')}
          <select name="parent_id" defaultValue={parentFor ?? ''} disabled={!canMoveUnder}>
            <option value="">{tb(l, 'cat_top')}</option>
            {top.filter((c) => c.id !== editing?.id).map((c) => <option key={c.id} value={c.id}>{c.names.pt ?? c.name}</option>)}
          </select>
        </label>
        {!canMoveUnder && <input type="hidden" name="parent_id" value="" />}
        <fieldset>
          <legend>{tb(l, 'cat_icon')}</legend>
          <div className="bo-icon-pick">
            {CATEGORY_ICONS.map((key) => (
              <label key={key} title={key}>
                <input type="radio" name="icon" value={key} defaultChecked={(editing?.icon ?? 'outros') === key} />
                <span><Icon name={key} size={22} /></span>
              </label>
            ))}
          </div>
        </fieldset>
        <div className="bo-actions"><button className="btn btn-primary">{tb(l, 'cat_save')}</button></div>
      </form>
    </Shell>
  );
}
