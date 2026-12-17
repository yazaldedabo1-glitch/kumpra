// Dossier d'identité d'un vendeur, vu par l'admin : pièce (recto/verso ou passeport) et selfie vidéo.
// Les fichiers passent par /admin/lojas/{id}/documento/{fichier}, qui vérifie la session admin.
import { tb, tl } from '@/lib/bo/i18n.ts';
import type { Shop } from '@/lib/bo/types.ts';
import { Badge } from './Shell.tsx';
import { shortDate } from './status.ts';

export function IdentityBadge({ l, shop }: { l: string; shop: Shop }) {
  const id = shop.identity;
  if (!id || (!id.has_front && !id.has_back && !id.has_selfie)) return <Badge tone="grey">{tb(l, 'id_none')}</Badge>;
  return id.complete ? <Badge tone="green">{tb(l, 'id_complete')}</Badge> : <Badge tone="yellow">{tb(l, 'id_incomplete')}</Badge>;
}

export function IdentityDossier({ l, shop }: { l: string; shop: Shop }) {
  const id = shop.identity;
  const file = (name: string) => `/admin/lojas/${shop.id}/documento/${name}`;
  const passport = id?.document_type === 'passport';
  const photo = (name: 'front' | 'back', has: boolean | undefined, label: string) => (
    <figure className="bo-id-doc">
      <figcaption>{label}</figcaption>
      {has ? (
        <a href={file(name)} target="_blank" rel="noopener" title={tb(l, 'id_open_full')}><img src={file(name)} alt={label} loading="lazy" /></a>
      ) : <p className="muted small">{tb(l, 'id_not_sent')}</p>}
    </figure>
  );
  return (
    <section className="bo-card bo-id-dossier">
      <header className="row">
        <h2>{tb(l, 'id_dossier')} <IdentityBadge l={l} shop={shop} /></h2>
        {id?.submitted_at && <span className="small muted">{tl(l, 'id_sent_on')} {shortDate(id.submitted_at, l)}</span>}
      </header>
      <p className="small">
        <strong>{id?.document_type ? tb(l, passport ? 'id_passport' : 'id_national_id') : '—'}</strong>
        {id?.document_number && <> · <span className="mono">{id.document_number}</span></>}
        {shop.owner && <> · {tl(l, 'owner')} {shop.owner.name ?? '—'} ({shop.owner.phone})</>}
      </p>
      <div className="bo-id-docs">
        {photo('front', id?.has_front, tb(l, passport ? 'id_passport_page' : 'id_front'))}
        {!passport && photo('back', id?.has_back, tb(l, 'id_back'))}
        <figure className="bo-id-doc">
          <figcaption>{tb(l, 'id_step_selfie').replace(/^\d\.\s*/, '')}</figcaption>
          {id?.has_selfie ? <video src={file('selfie')} controls playsInline preload="metadata" /> : <p className="muted small">{tb(l, 'id_not_sent')}</p>}
        </figure>
      </div>
      <p className="small muted">{tb(l, 'id_check_tip')}</p>
    </section>
  );
}
