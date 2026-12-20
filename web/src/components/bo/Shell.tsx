import Link from 'next/link';
import { demoMode } from '@/lib/bo/api.ts';
import { type BoKey, tb } from '@/lib/bo/i18n.ts';
import type { User } from '@/lib/bo/types.ts';
import { locales, localeNames } from '@/lib/i18n.ts';
import { logout, setLocale } from '@/app/(bo)/actions.ts';
import { ThemePicker } from '@/components/ThemePicker.tsx';
import { Icon } from '@/components/Icon.tsx';

export interface Flash { ok?: string; erro?: string }

type NavItem = [href: string, key: BoKey, icon: string];
type NavGroup = { label?: BoKey; items: NavItem[] };

const sellerNav: NavGroup[] = [{ items: [['/vendedor', 'overview', 'grid'], ['/vendedor/produtos', 'products', 'box'], ['/vendedor/favoritos', 'fav_nav', 'star'], ['/vendedor/encomendas', 'orders', 'cart'], ['/vendedor/receitas', 'revenue', 'cash'], ['/vendedor/loja', 'shop', 'store']] }];
/** Menu admin groupé par sections (comme un tableau de bord « verre dépoli »). */
const adminNav: NavGroup[] = [
  { items: [['/admin', 'overview', 'grid']] },
  { label: 'nav_catalog', items: [['/admin/lojas', 'shops', 'store'], ['/admin/produtos', 'products', 'box'], ['/admin/categorias', 'categories_nav', 'tag'], ['/admin/avaliacoes', 'reviews', 'star'], ['/admin/promocoes', 'promotions', 'percent']] },
  { label: 'nav_operations', items: [['/admin/encomendas', 'orders', 'cart'], ['/admin/estafetas', 'couriers', 'moto'], ['/admin/entregas', 'zones_nav', 'pin']] },
  { label: 'nav_finance', items: [['/admin/caixa', 'cash', 'cash'], ['/admin/reversamentos', 'payouts', 'payout'], ['/admin/relatorios', 'reports', 'chart']] },
  { label: 'nav_admin', items: [['/admin/equipa', 'team_nav', 'users']] },
];

/** Initiales pour la pastille du profil (« Yaz Dabo » -> « YD »). */
function initials(name: string): string {
  const parts = name.trim().split(/\s+/).filter((p) => /^\p{L}/u.test(p));
  return parts.length ? (parts[0][0] + (parts.length > 1 ? parts[parts.length - 1][0] : '')).toUpperCase() : '•';
}

export function Shell({ user, locale, area, path, title, subtitle, flash, children }: {
  user: User; locale: string; area: 'seller' | 'admin'; path: string; title: string; subtitle?: string; flash?: Flash; children: React.ReactNode;
}) {
  const nav = area === 'admin' ? adminNav : sellerNav;
  return (
    <div className={`bo-shell${area === 'admin' ? ' glass' : ''}`}>
      <aside className="bo-side">
        <Link href={area === 'admin' ? '/admin' : '/vendedor'} className="bo-logo">
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src="/logo-blanc.svg" alt="Kumpra" width={110} height={30} />
          <span>{tb(locale, area === 'admin' ? 'admin_space' : 'seller_space')}</span>
        </Link>
        <nav>
          {nav.map((g, i) => (
            <div key={g.label ?? i} className="bo-nav-group">
              {g.label && <span className="bo-nav-label">{tb(locale, g.label)}</span>}
              {g.items.map(([href, key, icon]) => (
                <Link key={href} href={href} className={path === href ? 'active' : undefined} aria-current={path === href ? 'page' : undefined}>
                  <Icon name={icon} size={18} />{tb(locale, key)}
                </Link>
              ))}
            </div>
          ))}
        </nav>
        <details className="bo-user">
          <summary>
            <span className="bo-user-id">
              <strong>{user.name ?? user.phone}</strong>
              <span>{user.phone}</span>
            </span>
            <span className="bo-user-chevron" aria-hidden="true">▾</span>
          </summary>
          <div className="bo-user-menu">
            <form action={setLocale} className="bo-langs">
              <input type="hidden" name="_back" value={path} />
              {locales.map((l) => (
                <button key={l} name="locale" value={l} className={l === locale ? 'active' : undefined}>{localeNames[l]}</button>
              ))}
            </form>
            <Link href="/conta/palavra-passe" className={path === '/conta/palavra-passe' ? 'active' : undefined}>
              <span aria-hidden="true">🔒</span>{tb(locale, 'password_nav')}
            </Link>
            <form action={logout}>
              <button><span aria-hidden="true">↪</span>{tb(locale, 'logout')}</button>
            </form>
          </div>
        </details>
      </aside>
      <main className="bo-main">
        {demoMode && <p className="bo-demo">{tb(locale, 'demo_banner')}</p>}
        {area === 'admin' ? (
          <>
            <div className="bo-topbar bo-noprint">
              <form action="/admin/produtos" method="get" className="bo-search" role="search">
                <Icon name="search" size={16} />
                <input type="search" name="q" placeholder={tb(locale, 'search_product')} aria-label={tb(locale, 'search_product')} />
              </form>
              <ThemePicker locale={locale} className="on-light" />
              <span className="bo-avatar" title={user.name ?? user.phone}>
                <span aria-hidden="true">{initials(user.name ?? '')}</span>
                <span className="bo-avatar-name">{user.name ?? user.phone}</span>
              </span>
            </div>
            <div className="bo-top">
              <div>
                <h1>{title}</h1>
                {subtitle && <p className="bo-subtitle">{subtitle}</p>}
              </div>
            </div>
          </>
        ) : (
          <div className="bo-top">
            <h1>{title}</h1>
            <ThemePicker locale={locale} className="on-light bo-noprint" />
          </div>
        )}
        {flash?.erro && <p className="bo-flash err" role="alert">{flash.erro}</p>}
        {flash?.ok && !flash.erro && <p className="bo-flash ok" role="status">{flash.ok === '1' ? tb(locale, 'saved') : flash.ok}</p>}
        {children}
      </main>
    </div>
  );
}

export function Badge({ tone, children }: { tone: 'green' | 'yellow' | 'red' | 'grey' | 'blue'; children: React.ReactNode }) {
  return <span className={`bo-badge ${tone}`}>{children}</span>;
}

export function Back({ path }: { path: string }) {
  return <input type="hidden" name="_back" value={path} />;
}

export function Stat({ label, value, href, hint, alert, icon, tone = 1 }: { label: string; value: string | number; href?: string; hint?: string; alert?: boolean; icon?: string; tone?: 1 | 2 | 3 | 4 }) {
  const inner = icon
    // avec icône : libellé + pastille en haut, chiffre en dessous (tableau admin)
    ? <><span className="bo-stat-head"><span className="bo-stat-label">{label}</span><span className={`bo-stat-icon t${tone}`}><Icon name={icon} size={18} /></span></span><span className="bo-stat-value">{value}</span>{hint && <span className="bo-stat-hint">{hint}</span>}</>
    : <><span className="bo-stat-value">{value}</span><span className="bo-stat-label">{label}</span>{hint && <span className="bo-stat-hint">{hint}</span>}</>;
  const cls = `bo-stat${alert ? ' alert' : ''}`;
  return href ? <Link href={href} className={cls}>{inner}</Link> : <div className={cls}>{inner}</div>;
}
