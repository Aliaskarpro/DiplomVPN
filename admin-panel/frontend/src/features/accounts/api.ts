import { apiDelete, apiGet, apiPost } from '@/lib/api';

export type Account = {
  id: string;
  username: string;
  email: string;
  status: 'active' | 'inactive';
  vpnStatus: 'online' | 'offline';
  vpnIp?: string;
  createdAt: string;
};

export type AccountDetail = Account & {
  passwordHash: string;
  lastLogin?: string;
};

export type VPNHistoryEntry = {
  id: string;
  timestamp: string;
  action: string;
  ipAddress: string;
};

export type RDPHistoryEntry = {
  id: string;
  user: string;
  ipAddress: string;
  connectedAt: string;
  disconnectedAt?: string;
  duration?: number;
};

export type PasswordHistoryEntry = {
  id: string;
  changedAt: string;
  changedBy: string;
};

export type AccountHistory = {
  vpn: VPNHistoryEntry[];
  rdp: RDPHistoryEntry[];
  password: PasswordHistoryEntry[];
};

export type CreateAccountPayload = {
  username: string;
  email: string;
  password?: string;
};

export type ResetPasswordPayload = {
  password?: string;
};

export async function getAccounts(filters?: {
  search?: string;
  status?: 'all' | 'active' | 'inactive';
  vpnStatus?: 'all' | 'online' | 'offline';
}): Promise<Account[]> {
  const params = new URLSearchParams();
  if (filters?.search) params.append('search', filters.search);
  if (filters?.status && filters.status !== 'all') params.append('status', filters.status);
  if (filters?.vpnStatus && filters.vpnStatus !== 'all') params.append('vpnStatus', filters.vpnStatus);

  return apiGet(`/accounts?${params.toString()}`);
}

export async function getAccountDetail(id: string): Promise<AccountDetail> {
  return apiGet(`/accounts/${id}`);
}

export async function getAccountHistory(id: string): Promise<AccountHistory> {
  return apiGet(`/accounts/${id}/history`);
}

export async function createAccount(payload: CreateAccountPayload): Promise<Account> {
  return apiPost('/accounts', payload);
}

export async function deleteAccount(id: string): Promise<{ success: boolean; message: string }> {
  return apiDelete(`/accounts/${id}`);
}

export async function resetPassword(id: string, payload?: ResetPasswordPayload): Promise<{ password: string }> {
  return apiPost(`/accounts/${id}/password/reset`, payload ?? {});
}

export async function downloadVpnConfig(id: string): Promise<string> {
  const response = await fetch(`/api/accounts/${id}/vpn-config`);
  return response.text();
}
