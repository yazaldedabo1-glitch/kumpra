import type { Metadata } from 'next';
import { locale } from '@/lib/bo/api.ts';
import { htmlLang, isLocale } from '@/lib/i18n.ts';
import { isTheme, THEME_COOKIE, themeBootScript } from '@/lib/themes.ts';
import { cookies } from 'next/headers';
import '../globals.css';
import './bo.css';

export const metadata: Metadata = { title: 'Kumpra · Gestão', robots: { index: false, follow: false }, icons: { icon: '/icon.png' } };

export default async function BackofficeLayout({ children }: { children: React.ReactNode }) {
  const l = await locale();
  const theme = (await cookies()).get(THEME_COOKIE)?.value;
  return (
    <html lang={isLocale(l) ? htmlLang[l] : 'pt'} data-theme={isTheme(theme) ? theme : 'kumpra'} suppressHydrationWarning>
      <head><script dangerouslySetInnerHTML={{ __html: themeBootScript }} /></head>
      <body className="bo">{children}</body>
    </html>
  );
}
