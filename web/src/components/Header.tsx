import Link from 'next/link';
import { type Locale, locales, localeNames, t } from '@/lib/i18n.ts';
import type { Category } from '@/lib/catalog.ts';
import { Icon } from './Icon.tsx';
import { ThemePicker } from './ThemePicker.tsx';

export function Header({ locale, categories, path = '' }: { locale: Locale; categories: Category[]; path?: string }) {
  return (
    <header className="header">
      <div className="wrap header-top">
        <Link href={`/${locale}`} className="logo" aria-label="Kumpra">
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src="/logo-blanc.svg" alt="Kumpra" width={132} height={36} />
        </Link>
        <span className="city"><Icon name="pin" size={16} /> Bissau</span>
        <nav className="langs" aria-label={t(locale, 'language')}>
          {locales.map((l) => (
            <Link key={l} href={`/${l}${path}`} hrefLang={l} className={l === locale ? 'active' : undefined} aria-current={l === locale ? 'true' : undefined}>
              {localeNames[l]}
            </Link>
          ))}
        </nav>
        <ThemePicker locale={locale} />
      </div>
      <nav className="wrap cats" aria-label={t(locale, 'categories')}>
        {categories.map((c) => (
          <Link key={c.slug} href={`/${locale}/c/${c.slug}`}>
            <Icon name={c.icon} size={16} /> {c.name}
          </Link>
        ))}
      </nav>
    </header>
  );
}
