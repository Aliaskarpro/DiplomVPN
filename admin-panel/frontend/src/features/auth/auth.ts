const AUTH_KEY = 'admin_panel_auth_v1';

const ADMIN_USERNAME = (import.meta.env.VITE_ADMIN_USERNAME as string | undefined) ?? 'admin';
const ADMIN_PASSWORD = (import.meta.env.VITE_ADMIN_PASSWORD as string | undefined) ?? 'DiplomVPN2026';

export function isAuthenticated(): boolean {
  return sessionStorage.getItem(AUTH_KEY) === 'ok';
}

export function login(username: string, password: string): boolean {
  if (username === ADMIN_USERNAME && password === ADMIN_PASSWORD) {
    sessionStorage.setItem(AUTH_KEY, 'ok');
    return true;
  }
  return false;
}

export function logout(): void {
  sessionStorage.removeItem(AUTH_KEY);
}
