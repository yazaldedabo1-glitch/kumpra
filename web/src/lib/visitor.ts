// Identifiant anonyme du navigateur pour les suggestions de produits (docs/suggestions.md).
// Créé seulement si le visiteur accepte les cookies ; effacé s'il refuse.
export const CONSENT_COOKIE = 'kumpra_consent';
export const VISITOR_COOKIE = 'kumpra_vid';
export const ONE_YEAR = 31536000;

export type Consent = 'yes' | 'no' | null;

/** Valeur d'un cookie dans « a=1; b=2 » (document.cookie ou en-tête Cookie). */
export function readCookie(header: string | null | undefined, name: string): string | null {
  for (const part of (header ?? '').split(';')) {
    const [key, ...rest] = part.trim().split('=');
    if (key === name) return decodeURIComponent(rest.join('='));
  }
  return null;
}

export function readConsent(header: string | null | undefined): Consent {
  const value = readCookie(header, CONSENT_COOKIE);
  return value === 'yes' || value === 'no' ? value : null;
}

/** Même format que celui accepté par l'API (16 à 36 caractères, lettres, chiffres, tirets). */
export function isVisitorId(value: string | null | undefined): value is string {
  return typeof value === 'string' && /^[A-Za-z0-9-]{16,36}$/.test(value);
}
