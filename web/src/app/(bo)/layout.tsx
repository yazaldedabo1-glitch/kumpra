import type { Metadata } from 'next';
import { locale } from '@/lib/bo/api.ts';
import { htmlLang, isLocale } from '@/lib/i18n.ts';
import '../globals.css';
import './bo.css';

export const metadata: Metadata = { title: 'Kumpra · Gestão', robots: { index: false, follow: false }, icons: { icon: '/icon.png' } };

export default async function BackofficeLayout({ children }: { children: React.ReactNode }) {
  const l = await locale();
  return (
    <html lang={isLocale(l) ? htmlLang[l] : 'pt'}>
      <body className="bo">{children}</body>
    </html>
  );
}
