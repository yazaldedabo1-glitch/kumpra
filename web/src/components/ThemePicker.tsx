'use client';

import { useEffect, useRef, useState } from 'react';
import { defaultTheme, isTheme, THEME_COOKIE, themeBarColor, themeLabel, themeName, themes, themeSwatches, type ThemeId } from '@/lib/themes.ts';

/** Bouton palette (en haut à droite) : change le thème tout de suite et le garde un an dans un cookie. */
export function ThemePicker({ locale, className = '' }: { locale: string; className?: string }) {
  const [current, setCurrent] = useState<ThemeId>(defaultTheme);
  const box = useRef<HTMLDetailsElement>(null);

  useEffect(() => {
    const t = document.documentElement.getAttribute('data-theme');
    if (isTheme(t)) setCurrent(t);
    // fermer le menu en touchant ailleurs
    const close = (e: MouseEvent) => {
      if (box.current?.open && !box.current.contains(e.target as Node)) box.current.open = false;
    };
    document.addEventListener('click', close);
    return () => document.removeEventListener('click', close);
  }, []);

  function choose(id: ThemeId) {
    document.documentElement.setAttribute('data-theme', id);
    document.querySelector('meta[name="theme-color"]')?.setAttribute('content', themeBarColor[id]);
    document.cookie = `${THEME_COOKIE}=${id}; path=/; max-age=31536000; samesite=lax`;
    setCurrent(id);
    if (box.current) box.current.open = false;
  }

  const label = themeLabel(locale);
  return (
    <details className={`theme-picker ${className}`} ref={box}>
      <summary aria-label={label} title={label}>
        <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
          <path d="M12 3a9 9 0 0 0 0 18c1.1 0 1.8-.9 1.8-1.8 0-.5-.2-.9-.5-1.2-.3-.3-.5-.7-.5-1.2 0-1 .8-1.8 1.8-1.8H17a4 4 0 0 0 4-4c0-4.4-4-8-9-8z" />
          <circle cx="7.5" cy="11.5" r="1.2" fill="currentColor" />
          <circle cx="10.5" cy="7.5" r="1.2" fill="currentColor" />
          <circle cx="15" cy="7.5" r="1.2" fill="currentColor" />
        </svg>
        <span className="theme-picker-text">{label}</span>
      </summary>
      <div className="theme-menu" role="menu" aria-label={label}>
        {themes.map((id) => (
          <button key={id} type="button" role="menuitemradio" aria-checked={id === current} className={id === current ? 'on' : undefined} onClick={() => choose(id)}>
            <span className="theme-swatch" aria-hidden="true">
              {themeSwatches[id].map((c, i) => <i key={i} style={{ background: c }} />)}
            </span>
            {themeName(id, locale)}
            {id === current && <span className="theme-check" aria-hidden="true">✓</span>}
          </button>
        ))}
      </div>
    </details>
  );
}
