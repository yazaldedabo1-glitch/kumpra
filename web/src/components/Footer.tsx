import { type Locale, t } from '@/lib/i18n.ts';
import { usingDemoData } from '@/lib/catalog.ts';
import { CookieSettingsLink } from './CookieConsent.tsx';
import { whatsappLink } from '@/lib/format.ts';
import { whatsappNumber } from '@/lib/site.ts';
import { Icon } from './Icon.tsx';

export function Footer({ locale }: { locale: Locale }) {
  return (
    <footer className="footer">
      <div className="wrap footer-inner">
        <div>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src="/logo.svg" alt="Kumpra" width={110} height={30} />
          <p>{t(locale, 'tagline')}</p>
          <p><CookieSettingsLink locale={locale} /></p>
        </div>
        <div className="sell">
          <strong>{t(locale, 'sell_title')}</strong>
          <p>{t(locale, 'sell_text')}</p>
          <a className="btn btn-outline" href={whatsappLink(whatsappNumber, t(locale, 'sell_message'))} target="_blank" rel="noopener">
            <Icon name="store" size={18} /> {t(locale, 'sell_cta')}
          </a>
          <p><a href="/entrar" className="small">{t(locale, 'seller_login')}</a></p>
        </div>
      </div>
      {usingDemoData && <p className="wrap demo">{t(locale, 'demo_note')}</p>}
    </footer>
  );
}
