import Link from 'next/link';
import { api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb } from '@/lib/bo/i18n.ts';
import type { AdminReview, Page } from '@/lib/bo/types.ts';
import { Back, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { Stars } from '@/components/Stars.tsx';
import { moderateReview } from '../../actions.ts';

/** Modération des avis : les plus récents d'abord, filtre sur les notes basses (là où se trouvent les insultes). */
export default async function AdminReviewsPage({ searchParams }: { searchParams: Promise<Flash & { notas?: string }> }) {
  const user = await requireUser(['admin']);
  const [l, query] = [await locale(), await searchParams];
  const low = query.notas === 'baixas';
  const { data } = await api<Page<AdminReview>>('GET', `/admin/reviews${low ? '?max_rating=2' : ''}`);
  const path = `/admin/avaliacoes${low ? '?notas=baixas' : ''}`;
  return (
    <Shell user={user} locale={l} area="admin" path="/admin/avaliacoes" title={tb(l, 'reviews_title')} flash={query}>
      <p className="bo-inline">
        <Link className={`btn btn-sm ${low ? 'btn-outline' : 'btn-primary'}`} href="/admin/avaliacoes">{tb(l, 'reviews_all')}</Link>
        <Link className={`btn btn-sm ${low ? 'btn-primary' : 'btn-outline'}`} href="/admin/avaliacoes?notas=baixas">{tb(l, 'reviews_low_only')}</Link>
      </p>
      {data.length === 0 && <p className="muted">{tb(l, 'nothing_here')}</p>}
      <div className="bo-list">
        {data.map((r) => (
          <article key={r.id} className="bo-card" style={r.status === 'hidden' ? { opacity: 0.6 } : undefined}>
            <header className="row">
              <span><Stars value={r.rating} /> <strong>{r.product?.name}</strong></span>
              <span className="small muted">{r.author.name ?? r.author.phone} · {new Date(r.created_at).toLocaleDateString(l === 'fr' ? 'fr-FR' : 'pt-PT')}</span>
            </header>
            {r.comment && <p>{r.comment}</p>}
            <form action={moderateReview} className="bo-inline">
              <Back path={path} />
              <input type="hidden" name="id" value={r.id} />
              {r.status === 'hidden' ? (
                <>
                  <span className="small muted">{tb(l, 'review_hidden')}</span>
                  <button className="btn btn-outline btn-sm" name="action" value="publish">{tb(l, 'publish')}</button>
                </>
              ) : (
                <button className="btn btn-outline btn-sm" name="action" value="hide">{tb(l, 'hide')}</button>
              )}
            </form>
          </article>
        ))}
      </div>
    </Shell>
  );
}
