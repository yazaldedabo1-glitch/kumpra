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

const LANGS: Record<string, string> = { pt: 'Português', kea: 'Kriol', fr: 'Français' };

export function ContractBadge({ l, shop }: { l: string; shop: Shop }) {
  const c = shop.contract;
  if (!c) return <Badge tone="grey">{tb(l, 'ct_none')}</Badge>;
  return c.current ? <Badge tone="green">{tb(l, 'ct_accepted')}</Badge> : <Badge tone="yellow">{tb(l, 'ct_old')}</Badge>;
}

/** Contrat vendeur accepté : qui, quand, langue, et la copie PDF (texte exact). */
export function ContractDossier({ l, shop }: { l: string; shop: Shop }) {
  const c = shop.contract;
  return (
    <section className="bo-card">
      <header className="row">
        <h2>{tb(l, 'ct_title')} <ContractBadge l={l} shop={shop} /></h2>
        {c && <span className="small muted">{tb(l, 'ct_version')} {c.version}</span>}
      </header>
      {c ? (
        <>
          <p className="small">
            {tl(l, 'ct_accepted_by')} <strong>{c.signer_name}</strong> · {shortDate(c.accepted_at, l)} · <span className="mono">{c.phone}</span>
            {' · '}{tl(l, 'ct_language')} {LANGS[c.locale] ?? c.locale}{c.ip ? <> · IP <span className="mono">{c.ip}</span></> : null}{c.channel ? ` · ${c.channel}` : ''}
          </p>
          <p><a className="btn btn-outline btn-sm" href={`/admin/lojas/${shop.id}/documento/contrato`} target="_blank" rel="noopener">{tb(l, 'ct_download')}</a></p>
          <p className="small muted">{tb(l, 'ct_admin_tip')}</p>
        </>
      ) : <p className="muted small">{tb(l, 'ct_todo')}</p>}
    </section>
  );
}
