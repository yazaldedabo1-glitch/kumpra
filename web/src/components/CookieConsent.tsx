'use client';

import { useEffect, useState } from 'react';
import { type Locale, t } from '@/lib/i18n.ts';
import { CONSENT_COOKIE, ONE_YEAR, VISITOR_COOKIE, isVisitorId, readConsent, readCookie } from '@/lib/visitor.ts';

/** Événement envoyé quand le visiteur accepte ou refuse : les suggestions se rechargent. */
export const CONSENT_EVENT = 'kumpra:consent';
/** Événement qui rouvre le bandeau (lien « Cookies e sugestões » du pied de page). */
export const OPEN_EVENT = 'kumpra:cookies';

function setCookie(name: string, value: string) {
  document.cookie = `${name}=${encodeURIComponent(value)}; path=/; max-age=${ONE_YEAR}; samesite=lax${location.protocol === 'https:' ? '; secure' : ''}`;
}

/**
 * Bandeau de consentement : le cookie d'identifiant anonyme (suggestions personnalisées) n'est créé
 * qu'après « Aceitar ». « Recusar » efface l'identifiant et l'historique gardé sur le serveur.
 */
export function CookieConsent({ locale }: { locale: Locale }) {
  const [open, setOpen] = useState(false);

  useEffect(() => {
    if (readConsent(document.cookie) === null) setOpen(true);
    const reopen = () => setOpen(true);
    window.addEventListener(OPEN_EVENT, reopen);
    return () => window.removeEventListener(OPEN_EVENT, reopen);
  }, []);

  async function choose(accept: boolean) {
    setCookie(CONSENT_COOKIE, accept ? 'yes' : 'no');
    if (accept) {
      if (!isVisitorId(readCookie(document.cookie, VISITOR_COOKIE))) setCookie(VISITOR_COOKIE, crypto.randomUUID());
    } else {
      await fetch('/api/sugestoes', { method: 'DELETE' }).catch(() => {});
      document.cookie = `${VISITOR_COOKIE}=; path=/; max-age=0`;
    }
    setOpen(false);
    window.dispatchEvent(new Event(CONSENT_EVENT));
  }

  if (!open) return null;
  return (
    <div className="cookie-banner" role="dialog" aria-live="polite" aria-label={t(locale, 'cookies_settings')}>
      <p>{t(locale, 'cookies_text')}</p>
      <div className="cookie-actions">
        <button type="button" className="btn btn-outline" onClick={() => choose(false)}>{t(locale, 'cookies_refuse')}</button>
        <button type="button" className="btn btn-caju" onClick={() => choose(true)}>{t(locale, 'cookies_accept')}</button>
      </div>
    </div>
  );
}

/** Lien du pied de page pour changer d'avis. */
export function CookieSettingsLink({ locale }: { locale: Locale }) {
  return (
    <button type="button" className="linklike small" onClick={() => window.dispatchEvent(new Event(OPEN_EVENT))}>
      {t(locale, 'cookies_settings')}
    </button>
  );
}
