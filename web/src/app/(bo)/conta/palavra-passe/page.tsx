import { locale, requireUser } from '@/lib/bo/api.ts';
import { tb } from '@/lib/bo/i18n.ts';
import { Back, type Flash, Shell } from '@/components/bo/Shell.tsx';
import { changePassword } from '../../actions.ts';

const PATH = '/conta/palavra-passe';

/** Vendeur ou admin : choisir ou changer son mot de passe. */
export default async function PasswordPage({ searchParams }: { searchParams: Promise<Flash> }) {
  const user = await requireUser(['admin', 'seller', 'customer']);
  const [l, flash] = [await locale(), await searchParams];
  return (
    <Shell user={user} locale={l} area={user.role === 'admin' ? 'admin' : 'seller'} path={PATH} title={tb(l, 'password_page')} flash={flash}>
      <form action={changePassword} className="bo-form bo-card narrow">
        <Back path={PATH} />
        <p className="small muted">{tb(l, 'password_page_text')}</p>
        <input type="hidden" name="username" autoComplete="username" value={user.email ?? user.phone} readOnly />
        {user.has_password && (
          <label>{tb(l, 'current_password')}<input name="current_password" type="password" autoComplete="current-password" required /></label>
        )}
        <label>{tb(l, 'new_password')}<input name="password" type="password" autoComplete="new-password" minLength={8} required /></label>
        <label>{tb(l, 'password_confirm')}<input name="password_confirmation" type="password" autoComplete="new-password" minLength={8} required /></label>
        <p className="small muted">{tb(l, 'password_hint')}</p>
        <button className="btn btn-primary">{tb(l, 'save')}</button>
      </form>
    </Shell>
  );
}
