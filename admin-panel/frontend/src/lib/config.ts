const defaultApiUrl = '/api';
const defaultWsUrl = '/';

export const appConfig = {
  apiUrl: (import.meta.env.VITE_API_URL as string | undefined) ?? defaultApiUrl,
  wsUrl: (import.meta.env.VITE_WS_URL as string | undefined) ?? defaultWsUrl
};

export function withApiPath(path: string): string {
  const normalizedPath = path.startsWith('/') ? path : `/${path}`;
  return `${appConfig.apiUrl.replace(/\/$/, '')}${normalizedPath}`;
}
