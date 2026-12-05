import { demoMode, locale } from '@/lib/bo/api.ts';
import { tb } from '@/lib/bo/i18n.ts';
import { requestCode, verifyCode } from '../actions.ts';

export default async function LoginPage({ searchParams }: { searchParams: Promise<{ tel?: string; msg?: string; erro?: string }> }) {
  const { tel, msg, erro } = await searchParams;
  const l = await locale();
  return (
    <main className="bo-login">
      <div className="bo-login-card">
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img src="/logo.svg" alt="Kumpra" width={140} height={38} />
        <h1>{tb(l, 'login_title')}</h1>
        <p className="muted">{tb(l, 'login_text')}</p>
        {erro && <p className="bo-flash err" role="alert">{erro === 'role' ? tb(l, 'role_denied') : erro}</p>}
        {tel ? (
          <form action={verifyCode} className="bo-form">
            <p className="small">{msg ?? `${tb(l, 'code_sent_to')} ${tel}`}</p>
            <input type="hidden" name="phone" value={tel} />
            <label>{tb(l, 'code')}
              <input name="code" inputMode="numeric" autoComplete="one-time-code" pattern="\d{6}" maxLength={6} required autoFocus />
            </label>
            <button className="btn btn-primary">{tb(l, 'enter')}</button>
            <a href="/entrar" className="small">{tb(l, 'other_number')}</a>
          </form>
        ) : (
          <form action={requestCode} className="bo-form">
            <label>{tb(l, 'phone')}
              <span className="bo-prefix"><span>+245</span><input name="phone" type="tel" inputMode="tel" autoComplete="tel-national" placeholder="955 12 34 56" required /></span>
            </label>
            <button className="btn btn-primary">{tb(l, 'send_code')}</button>
          </form>
        )}
        {demoMode && (
          <div className="bo-demo small">
            <p>{tb(l, 'demo_login')}</p>
            <p><a href="/vendedor">{tb(l, 'seller_space')}</a> · <a href="/admin">{tb(l, 'admin_space')}</a></p>
          </div>
        )}
      </div>
    </main>
  );
}
