import type { Metadata, Viewport } from 'next';
import { notFound } from 'next/navigation';
import { htmlLang, isLocale, locales, t } from '@/lib/i18n.ts';
import { siteUrl } from '@/lib/site.ts';
import { CookieConsent } from '@/components/CookieConsent.tsx';
import { themeBootScript } from '@/lib/themes.ts';
import '../globals.css';

export const dynamicParams = false;

export function generateStaticParams() {
  return locales.map((locale) => ({ locale }));
}

export async function generateMetadata({ params }: { params: Promise<{ locale: string }> }): Promise<Metadata> {
  const { locale } = await params;
  if (!isLocale(locale)) return {};
  return {
    metadataBase: new URL(siteUrl),
    title: { default: `Kumpra · ${t(locale, 'tagline')}`, template: '%s · Kumpra' },
    description: t(locale, 'hero_text'),
    icons: { icon: '/icon.png', apple: '/icon.png' },
    openGraph: { siteName: 'Kumpra', type: 'website', locale: htmlLang[locale] },
  };
}

export const viewport: Viewport = { themeColor: '#0F6B4F', width: 'device-width', initialScale: 1 };

export default async function LocaleLayout({ children, params }: { children: React.ReactNode; params: Promise<{ locale: string }> }) {
  const { locale } = await params;
  if (!isLocale(locale)) notFound();
  return (
    <html lang={htmlLang[locale]} suppressHydrationWarning>
      <head><script dangerouslySetInnerHTML={{ __html: themeBootScript }} /></head>
      <body>{children}<CookieConsent locale={locale} /></body>
    </html>
  );
}
