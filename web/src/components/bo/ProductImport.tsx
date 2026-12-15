'use client';
// Formulaire d'import : « Verificar » montre l'aperçu ou les erreurs, « Importar » crée les produits.
import { type FormEvent, startTransition, useActionState } from 'react';
import { type ImportState, importProducts } from '@/app/(bo)/import-actions.ts';
import { tb, tf } from '@/lib/bo/i18n.ts';
import { fcfa } from '@/lib/format.ts';

export function ProductImport({ locale: l, templateHref, shopId }: { locale: string; templateHref: string; shopId?: number }) {
  const [state, action, pending] = useActionState<ImportState, FormData>(importProducts, { status: 'idle' });

  // envoi manuel : une action de formulaire viderait le fichier choisi, alors qu'« Importar » renvoie le même
  const submit = (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    const fd = new FormData(e.currentTarget);
    const button = (e.nativeEvent as SubmitEvent).submitter as HTMLButtonElement | null;
    if (button?.name) fd.set(button.name, button.value);
    startTransition(() => action(fd));
  };

  return (
    <div className="bo-import">
      <p>{tb(l, 'import_intro')}</p>
      <p className="small muted">{tb(l, 'import_columns')}</p>
      <p><a className="btn btn-outline" href={templateHref} download>{tb(l, 'import_template')}</a></p>

      <form onSubmit={submit} className="bo-form">
        {shopId ? <input type="hidden" name="shop_id" value={shopId} /> : null}
        <label>
          {tb(l, 'import_file')}
          <input type="file" name="file" accept=".csv,text/csv,text/plain" required />
        </label>
        <label className="bo-check">
          <input type="checkbox" name="draft" value="1" /> {tb(l, 'import_as_draft')}
        </label>
        <p>
          <button className="btn btn-outline" type="submit" name="mode" value="check" disabled={pending}>{tb(l, 'import_check')}</button>{' '}
          {state.status === 'preview' && (
            <button className="btn btn-primary" type="submit" name="mode" value="import" disabled={pending}>{tb(l, 'import_run')}</button>
          )}
        </p>
      </form>

      {state.status === 'failed' && <p className="bo-flash err">{state.message}</p>}
      {state.status === 'done' && <p className="bo-flash ok" data-testid="import-done">{state.message}</p>}
      {state.status === 'preview' && (
        <p className="bo-flash ok">{tf(l, 'import_ready', { products: state.products ?? 0, variants: state.variants ?? 0, photos: state.photos ?? 0 })}</p>
      )}

      {state.status === 'errors' && (
        <>
          <p className="bo-flash err">{state.message}</p>
          <h2>{tb(l, 'import_errors')}</h2>
          <table className="bo-table">
            <thead><tr><th>{tb(l, 'import_line')}</th><th /></tr></thead>
            <tbody>
              {(state.errors ?? []).map((e, i) => (
                <tr key={i}><td className="num">{e.line || '—'}</td><td>{e.message}</td></tr>
              ))}
            </tbody>
          </table>
        </>
      )}

      {(state.warnings ?? []).length > 0 && (
        <>
          <h2>{tb(l, 'import_warnings')}</h2>
          <ul>{state.warnings!.map((w, i) => <li key={i}>{w}</li>)}</ul>
        </>
      )}

      {(state.status === 'preview' || state.status === 'done') && (state.preview ?? []).length > 0 && (
        <table className="bo-table">
          <thead>
            <tr><th>{tb(l, 'import_line')}</th><th>{tb(l, 'name')}</th><th>{tb(l, 'import_variants')}</th><th>{tb(l, 'price')}</th><th>{tb(l, 'stock')}</th><th>{tb(l, 'import_photos')}</th></tr>
          </thead>
          <tbody>
            {state.preview!.map((p) => (
              <tr key={p.line}>
                <td className="num">{p.line}</td><td>{p.name}</td><td className="num">{p.variants}</td>
                <td className="num">{fcfa(p.price_from)}</td><td className="num">{p.stock}</td><td className="num">{p.photos}</td>
              </tr>
            ))}
          </tbody>
        </table>
      )}
    </div>
  );
}
