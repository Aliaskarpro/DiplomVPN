import { FormEvent, useState } from 'react';
import { Navigate, useLocation, useNavigate } from 'react-router-dom';
import { isAuthenticated, login } from '@/features/auth/auth';

export function LoginPage() {
  const navigate = useNavigate();
  const location = useLocation();
  const [username, setUsername] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState<string | null>(null);

  if (isAuthenticated()) {
    return <Navigate to="/dashboard" replace />;
  }

  function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const success = login(username.trim(), password);

    if (!success) {
      setError('Неверный логин или пароль');
      return;
    }

    const from = (location.state as { from?: { pathname?: string } } | null)?.from?.pathname;
    navigate(from ?? '/dashboard', { replace: true });
  }

  return (
    <section className="min-h-screen bg-gradient-to-br from-slate-100 via-white to-blue-50 p-4">
      <div className="mx-auto flex min-h-[calc(100vh-2rem)] w-full max-w-md items-center justify-center">
        <article className="w-full rounded-2xl border border-border bg-white p-6 shadow-lg">
          <h1 className="font-display text-3xl font-bold text-gray-900">Вход в админку</h1>
          <p className="mt-2 text-sm text-gray-600">Введите логин и пароль для доступа к панели управления.</p>

          <form className="mt-6 space-y-4" onSubmit={handleSubmit}>
            <label className="block text-sm text-gray-700" htmlFor="username">
              Логин
            </label>
            <input
              id="username"
              className="w-full rounded-xl border border-border px-3 py-2 outline-none transition focus:border-accent"
              autoComplete="username"
              value={username}
              onChange={(event) => setUsername(event.target.value)}
              required
            />

            <label className="block text-sm text-gray-700" htmlFor="password">
              Пароль
            </label>
            <input
              id="password"
              type="password"
              className="w-full rounded-xl border border-border px-3 py-2 outline-none transition focus:border-accent"
              autoComplete="current-password"
              value={password}
              onChange={(event) => setPassword(event.target.value)}
              required
            />

            {error ? <p className="text-sm text-red-600">{error}</p> : null}

            <button
              type="submit"
              className="w-full rounded-xl bg-accent px-4 py-2 font-semibold text-white transition hover:opacity-90"
            >
              Войти
            </button>
          </form>
        </article>
      </div>
    </section>
  );
}
