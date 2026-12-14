// Thèmes au choix : la même liste que l'app client (mobile/client/lib/theme.dart).
// Les couleurs vivent dans globals.css ([data-theme="…"]) ; ici, les noms et l'aperçu du bouton.
import type { Locale } from './i18n.ts';

export const themes = ['kumpra', 'oceano', 'por-do-sol', 'hibisco', 'violeta', 'noite'] as const;
export type ThemeId = (typeof themes)[number];
export const defaultTheme: ThemeId = 'kumpra';
/** Cookie lu avant l'affichage (script en tête de page) : pas de flash de l'ancien thème. */
export const THEME_COOKIE = 'kumpra_theme';

export function isTheme(value: unknown): value is ThemeId {
  return typeof value === 'string' && (themes as readonly string[]).includes(value);
}

/** Aperçu dans le menu : couleur principale, accent, fond. */
export const themeSwatches: Record<ThemeId, [string, string, string]> = {
  kumpra: ['#0F6B4F', '#F5B700', '#FAF6EC'],
  oceano: ['#0B5A7A', '#FF8C61', '#F3F7F9'],
  'por-do-sol': ['#A63D1F', '#F4A93B', '#FCF6F0'],
  hibisco: ['#B0175B', '#FFB627', '#FFF8FA'],
  violeta: ['#5A2E8A', '#F2B33D', '#FAF8FD'],
  noite: ['#1C7A5A', '#F5B700', '#101614'],
};

/** Couleur de la barre du navigateur sur téléphone. */
export const themeBarColor: Record<ThemeId, string> = {
  kumpra: '#0F6B4F', oceano: '#0B5A7A', 'por-do-sol': '#A63D1F', hibisco: '#B0175B', violeta: '#5A2E8A', noite: '#101614',
};

const names: Record<ThemeId, Record<Locale, string>> = {
  kumpra: { pt: 'Clássico', kea: 'Klásiku', fr: 'Classique' },
  oceano: { pt: 'Oceano', kea: 'Oseanu', fr: 'Océan' },
  'por-do-sol': { pt: 'Pôr do sol', kea: 'Sol na kai', fr: 'Coucher de soleil' },
  hibisco: { pt: 'Hibisco', kea: 'Ibisku', fr: 'Hibiscus' },
  violeta: { pt: 'Violeta', kea: 'Violeta', fr: 'Violette' },
  noite: { pt: 'Noite (escuro)', kea: 'Noti (sukuru)', fr: 'Nuit (sombre)' },
};
const label: Record<Locale, string> = { pt: 'Tema', kea: 'Tema', fr: 'Thème' };

function loc(l: string): Locale {
  return l === 'kea' || l === 'fr' ? l : 'pt';
}
export function themeName(id: ThemeId, l: string): string {
  return names[id][loc(l)];
}
export function themeLabel(l: string): string {
  return label[loc(l)];
}

/** Script en tête de page : applique le thème du cookie avant le premier affichage (pages statiques comprises). */
export const themeBootScript = `(function(){try{var m=document.cookie.match(/(?:^|; )${THEME_COOKIE}=([a-z-]+)/);var t=m&&${JSON.stringify(themes)}.indexOf(m[1])>=0?m[1]:'${defaultTheme}';document.documentElement.setAttribute('data-theme',t);var c=${JSON.stringify(themeBarColor)}[t];var e=document.querySelector('meta[name="theme-color"]');if(e)e.setAttribute('content',c);}catch(e){}})();`;
