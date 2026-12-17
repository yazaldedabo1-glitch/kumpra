import Link from 'next/link';
import { redirect } from 'next/navigation';
import { api, locale, requireUser } from '@/lib/bo/api.ts';
import { tb } from '@/lib/bo/i18n.ts';
import type { SellerContract } from '@/lib/bo/types.ts';
import { Back, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { ContractText } from '@/components/bo/ContractText.tsx';
import { shortDate } from '@/components/bo/status.ts';
import { getMyShop } from '@/lib/bo/seller.ts';
import { acceptContract } from '../../actions.ts';

const LANGS: Record<string, string> = { pt: 'Português', kea: 'Kriol', fr: 'Français' };

/** Contrat vendeur : lecture en pt, kriol ou fr, case à cocher, nom, validation ; copie PDF ensuite. */
export default async function ContractPage({ searchParams }: { searchParams: Promise<Flash & { lingua?: string }> }) {
  const user = await requireUser();
  const [l, flash, shop] = [await locale(), await searchParams, await getMyShop()];
  if (!shop) redirect('/vendedor');
  const path = '/vendedor/contrato';
  const { data: contract } = await api<{ data: SellerContract }>('GET', '/seller/contract');
  const lang = flash.lingua && contract.texts[flash.lingua] ? flash.lingua : (contract.texts[l] ? l : 'pt');
  const text = contract.texts[lang];
  const accepted = contract.accepted;

  return (
    <Shell user={user} locale={l} area="seller" path={path} title={tb(l, 'ct_title')} flash={flash}>
      {accepted?.current ? (
        <section className="bo-card">
          <p className="bo-flash ok">✓ {tb(l, 'ct_accepted')} · {tb(l, 'ct_accepted_by')} <strong>{accepted.signer_name}</strong> · {shortDate(accepted.accepted_at, l)} · {LANGS[accepted.locale] ?? accepted.locale}</p>
          <p><a className="btn btn-primary" href="/vendedor/contrato/copia">{tb(l, 'ct_download')}</a></p>
        </section>
      ) : (
        <>
          {accepted && <p className="bo-flash err">{tb(l, 'ct_new_version')}</p>}
          <p className="muted">{tb(l, 'ct_intro')}</p>
        </>
      )}
      <p className="bo-inline">
        {Object.keys(contract.texts).map((k) => (
          <Link key={k} className={`btn btn-sm ${k === lang ? 'btn-primary' : 'btn-outline'}`} href={`${path}?lingua=${k}`}>{LANGS[k] ?? k}</Link>
        ))}
      </p>
      <article className="bo-card bo-contract">
        <h2>{text.title}</h2>
        <p className="small muted">{tb(l, 'ct_version')} {contract.version}</p>
        <ContractText body={text.body} />
      </article>
      {!accepted?.current && (
        <form action={acceptContract} className="bo-form bo-card narrow">
          <Back path={`${path}?lingua=${lang}`} />
          <input type="hidden" name="_done" value={path} />
          <input type="hidden" name="version" value={contract.version} />
          <input type="hidden" name="locale" value={lang} />
          <label>{tb(l, 'ct_name')}<input name="signer_name" required minLength={3} maxLength={120} defaultValue={user.name ?? ''} /></label>
          <label className="bo-check"><input type="checkbox" name="accepted" required /> <strong>{tb(l, 'ct_check')}</strong></label>
          <button className="btn btn-primary">{tb(l, 'ct_accept')}</button>
        </form>
      )}
    </Shell>
  );
}
