import Link from 'next/link';
import { demoMode } from '@/lib/bo/api.ts';
import { type BoKey, tb } from '@/lib/bo/i18n.ts';
import type { User } from '@/lib/bo/types.ts';
import { locales, localeNames } from '@/lib/i18n.ts';
import { logout, setLocale } from '@/app/(bo)/actions.ts';
import { ThemePicker } from '@/components/ThemePicker.tsx';

export interface Flash { ok?: string; erro?: string }

const sellerNav: [string, BoKey][] = [['/vendedor', 'overview'], ['/vendedor/produtos', 'products'], ['/vendedor/favoritos', 'fav_nav'], ['/vendedor/encomendas', 'orders'], ['/vendedor/receitas', 'revenue'], ['/vendedor/loja', 'shop']];
const adminNav: [string, BoKey][] = [['/admin', 'overview'], ['/admin/lojas', 'shops'], ['/admin/produtos', 'products'], ['/admin/categorias', 'categories_nav'], ['/admin/avaliacoes', 'reviews'], ['/admin/promocoes', 'promotions'], ['/admin/encomendas', 'orders'], ['/admin/estafetas', 'couriers'], ['/admin/entregas', 'zones_nav'], ['/admin/caixa', 'cash'], ['/admin/reversamentos', 'payouts'], ['/admin/relatorios', 'reports'], ['/admin/equipa', 'team_nav']];

export function Shell({ user, locale, area, path, title, flash, children }: {
  user: User; locale: string; area: 'seller' | 'admin'; path: string; title: string; flash?: Flash; children: React.ReactNode;
}) {
  const nav = area === 'admin' ? adminNav : sellerNav;
  return (
    <div className="bo-shell">
      <aside className="bo-side">
        <Link href={area === 'admin' ? '/admin' : '/vendedor'} className="bo-logo">
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src="/logo-blanc.svg" alt="Kumpra" width={110} height={30} />
          <span>{tb(locale, area === 'admin' ? 'admin_space' : 'seller_space')}</span>
        </Link>
        <nav>
          {nav.map(([href, key]) => (
            <Link key={href} href={href} className={path === href ? 'active' : undefined} aria-current={path === href ? 'page' : undefined}>{tb(locale, key)}</Link>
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
        <div className="bo-top">
          <h1>{title}</h1>
          <ThemePicker locale={locale} className="on-light bo-noprint" />
        </div>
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

export function Stat({ label, value, href, hint, alert }: { label: string; value: string | number; href?: string; hint?: string; alert?: boolean }) {
  const inner = <><span className="bo-stat-value">{value}</span><span className="bo-stat-label">{label}</span>{hint && <span className="bo-stat-hint">{hint}</span>}</>;
  const cls = `bo-stat${alert ? ' alert' : ''}`;
  return href ? <Link href={href} className={cls}>{inner}</Link> : <div className={cls}>{inner}</div>;
}
