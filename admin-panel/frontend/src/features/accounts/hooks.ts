import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  createAccount,
  deleteAccount,
  downloadVpnConfig,
  getAccountDetail,
  getAccountHistory,
  getAccounts,
  resetPassword,
  type CreateAccountPayload
} from './api';

export function useAccounts(filters?: {
  search?: string;
  status?: 'all' | 'active' | 'inactive';
  vpnStatus?: 'all' | 'online' | 'offline';
}) {
  return useQuery({
    queryKey: ['accounts', filters],
    queryFn: () => getAccounts(filters),
    refetchInterval: 30_000
  });
}

export function useAccountDetail(id: string) {
  return useQuery({
    queryKey: ['accounts', id],
    queryFn: () => getAccountDetail(id),
    enabled: !!id,
    refetchInterval: 30_000
  });
}

export function useAccountHistory(id: string) {
  return useQuery({
    queryKey: ['accounts', id, 'history'],
    queryFn: () => getAccountHistory(id),
    enabled: !!id,
    refetchInterval: 30_000
  });
}

export function useCreateAccount() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: (payload: CreateAccountPayload) => createAccount(payload),
    onSuccess: (newAccount) => {
      void queryClient.invalidateQueries({ queryKey: ['accounts'] });
      void queryClient.setQueryData(['accounts', newAccount.id], newAccount);
    }
  });
}

export function useDeleteAccount() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: (id: string) => deleteAccount(id),
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: ['accounts'] });
    }
  });
}

export function useResetPassword() {
  return useMutation({
    mutationFn: ({ id, password }: { id: string; password?: string }) => resetPassword(id, { password })
  });
}

export function useDownloadVpnConfig() {
  return useMutation({
    mutationFn: (id: string) => downloadVpnConfig(id)
  });
}
