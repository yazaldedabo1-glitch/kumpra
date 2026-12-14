import Link from 'next/link';
import { demoMode, locale } from '@/lib/bo/api.ts';
import { tb } from '@/lib/bo/i18n.ts';
import { ThemePicker } from '@/components/ThemePicker.tsx';
import { passwordLogin, register, requestCode, verifyCode } from '../actions.ts';

type Search = { modo?: string; tel?: string; msg?: string; erro?: string; login?: string };

/** Connexion : numéro ou e-mail + mot de passe (par défaut), code SMS en secours, création de compte. */
export default async function LoginPage({ searchParams }: { searchParams: Promise<Search> }) {
  const { modo, tel, msg, erro, login } = await searchParams;
  const l = await locale();
  const mode = modo === 'codigo' || tel ? 'code' : modo === 'criar' ? 'create' : 'password';
  const phoneInput = (
    <span className="bo-prefix"><span>+245</span><input name="phone" type="tel" inputMode="tel" autoComplete="tel-national" placeholder="955 12 34 56" required /></span>
  );
  return (
    <main className="bo-login">
      <ThemePicker locale={l} className="bo-login-theme" />
      <div className="bo-login-card">
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img src="/logo.svg" alt="Kumpra" width={140} height={38} />
        <h1>{tb(l, mode === 'create' ? 'create_account' : 'login_title')}</h1>
        <p className="muted">{tb(l, mode === 'create' ? 'create_account_text' : 'login_text')}</p>
        {erro && <p className="bo-flash err" role="alert">{erro === 'role' ? tb(l, 'role_denied') : erro}</p>}

        {mode === 'password' && (
          <form action={passwordLogin} className="bo-form">
            <label>{tb(l, 'login_id')}
              <input name="login" autoComplete="username" placeholder="955 12 34 56" defaultValue={login} required autoFocus={!login} />
            </label>
            <label>{tb(l, 'password')}
              <input name="password" type="password" autoComplete="current-password" required autoFocus={!!login} />
            </label>
            <button className="btn btn-primary">{tb(l, 'enter')}</button>
          </form>
        )}

        {mode === 'create' && (
          <form action={register} className="bo-form">
            <label>{tb(l, 'your_name')}<input name="name" autoComplete="name" minLength={2} maxLength={80} required autoFocus /></label>
            <label>{tb(l, 'phone')}{phoneInput}</label>
            <label>{tb(l, 'email_optional')}<input name="email" type="email" autoComplete="email" maxLength={120} /></label>
            <label>{tb(l, 'password')}<input name="password" type="password" autoComplete="new-password" minLength={8} required /></label>
            <label>{tb(l, 'password_confirm')}<input name="password_confirmation" type="password" autoComplete="new-password" minLength={8} required /></label>
            <p className="small muted">{tb(l, 'password_hint')}</p>
            <button className="btn btn-primary">{tb(l, 'create_account')}</button>
          </form>
        )}

        {mode === 'code' && (tel ? (
          <form action={verifyCode} className="bo-form">
            <p className="small">{msg ?? `${tb(l, 'code_sent_to')} ${tel}`}</p>
            <input type="hidden" name="phone" value={tel} />
            <label>{tb(l, 'code')}
              <input name="code" inputMode="numeric" autoComplete="one-time-code" pattern="\d{6}" maxLength={6} required autoFocus />
            </label>
            <button className="btn btn-primary">{tb(l, 'enter')}</button>
            <a href="/entrar?modo=codigo" className="small">{tb(l, 'other_number')}</a>
          </form>
        ) : (
          <form action={requestCode} className="bo-form">
            <label>{tb(l, 'phone')}{phoneInput}</label>
            <button className="btn btn-primary">{tb(l, 'send_code')}</button>
          </form>
        ))}

        <p className="bo-login-links small">
          {mode !== 'password' && <Link href="/entrar">{tb(l, mode === 'create' ? 'have_account' : 'login_with_password')}</Link>}
          {mode !== 'create' && <Link href="/entrar?modo=criar">{tb(l, 'create_account')}</Link>}
          {mode !== 'code' && <Link href="/entrar?modo=codigo">{tb(l, 'login_with_code')}</Link>}
        </p>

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
