import { withApiPath } from '@/lib/config';

export class ApiError extends Error {
  public readonly status: number;

  constructor(message: string, status: number) {
    super(message);
    this.name = 'ApiError';
    this.status = status;
  }
}

type RequestMethod = 'GET' | 'POST' | 'DELETE';
type RequestCredentialsMode = 'omit' | 'same-origin' | 'include';

const credentialsMode =
  ((import.meta.env.VITE_API_CREDENTIALS as RequestCredentialsMode | undefined) ?? 'omit');

async function request<T>(path: string, method: RequestMethod, body?: unknown): Promise<T> {
  const response = await fetch(withApiPath(path), {
    method,
    credentials: credentialsMode,
    headers: {
      'Content-Type': 'application/json'
    },
    body: body ? JSON.stringify(body) : undefined
  });

  if (!response.ok) {
    let message = `Request failed with status ${response.status}`;
    try {
      const data = (await response.json()) as { error?: string };
      if (data.error) {
        message = data.error;
      }
    } catch {
      // Keep fallback message when response is not JSON.
    }
    throw new ApiError(message, response.status);
  }

  if (response.status === 204) {
    return undefined as T;
  }

  return (await response.json()) as T;
}

export async function apiGet<T>(path: string): Promise<T> {
  return request<T>(path, 'GET');
}

export async function apiPost<T, TBody = unknown>(path: string, body?: TBody): Promise<T> {
  return request<T>(path, 'POST', body);
}

export async function apiDelete<T>(path: string): Promise<T> {
  return request<T>(path, 'DELETE');
}
