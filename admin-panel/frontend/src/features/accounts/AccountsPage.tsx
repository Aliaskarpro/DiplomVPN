import { useMemo, useState } from 'react';
import { Download, Eye, Trash2, Plus, Search } from 'lucide-react';
import { useNavigate } from 'react-router-dom';
import { ActionButton } from '@/components/ui/ActionButton';
import { ConfirmModal } from '@/components/ui/ConfirmModal';
import { SectionCard } from '@/components/ui/SectionCard';
import { StatusBadge } from '@/components/ui/StatusBadge';
import { useAccounts, useDeleteAccount, useDownloadVpnConfig } from './hooks';
import { CreateAccountModal } from './CreateAccountModal';
import type { Account } from './api';

type Toast = {
  type: 'success' | 'error';
  message: string;
} | null;

export function AccountsPage() {
  const [searchTerm, setSearchTerm] = useState('');
  const [statusFilter, setStatusFilter] = useState<'all' | 'active' | 'inactive'>('all');
  const [vpnStatusFilter, setVpnStatusFilter] = useState<'all' | 'online' | 'offline'>('all');
  const [toast, setToast] = useState<Toast>(null);
  const [isCreateModalOpen, setIsCreateModalOpen] = useState(false);
  const [pendingDeleteAccount, setPendingDeleteAccount] = useState<Account | null>(null);
  const navigate = useNavigate();

  const accountsQuery = useAccounts({
    search: searchTerm,
    status: statusFilter,
    vpnStatus: vpnStatusFilter
  });

  const deleteMutation = useDeleteAccount();
  const downloadMutation = useDownloadVpnConfig();

  const filteredAccounts = useMemo(() => {
    return accountsQuery.data ?? [];
  }, [accountsQuery.data]);

  const handleDelete = async (accountId: string) => {
    try {
      await deleteMutation.mutateAsync(accountId);
      setToast({ type: 'success', message: 'Аккаунт удален успешно' });
      setPendingDeleteAccount(null);
    } catch (error) {
      setToast({
        type: 'error',
        message: error instanceof Error ? error.message : 'Ошибка при удалении'
      });
    }
  };

  const handleDownload = async (accountId: string, username: string) => {
    try {
      const configContent = await downloadMutation.mutateAsync(accountId);
      const element = document.createElement('a');
      element.setAttribute('href', 'data:text/plain;charset=utf-8,' + encodeURIComponent(configContent));
      const safeName = username.toLowerCase().replace(/[^a-z0-9_-]/g, '').slice(0, 20) || accountId.slice(0, 8);
      element.setAttribute('download', `wg-${safeName}-${Date.now()}.conf`);
      element.style.display = 'none';
      document.body.appendChild(element);
      element.click();
      document.body.removeChild(element);
      setToast({ type: 'success', message: 'VPN конфиг скачан' });
    } catch (error) {
      setToast({
        type: 'error',
        message: error instanceof Error ? error.message : 'Ошибка при скачивании'
      });
    }
  };

  return (
    <section className="space-y-6">
      <header className="flex items-center justify-between">
        <div>
          <h2 className="font-display text-3xl font-bold">Аккаунты</h2>
          <p className="mt-2 text-gray-600">Управление учетными записями, VPN и RDP доступом.</p>
        </div>
        <ActionButton onClick={() => setIsCreateModalOpen(true)}>
          <Plus className="mr-2 h-4 w-4" />
          Создать аккаунт
        </ActionButton>
      </header>

      {toast ? (
        <div
          className={
            toast.type === 'success'
              ? 'rounded-xl border border-emerald-200 bg-emerald-50 p-3 text-emerald-700'
              : 'rounded-xl border border-rose-200 bg-rose-50 p-3 text-rose-700'
          }
        >
          {toast.message}
        </div>
      ) : null}

      <SectionCard
        title="Фильтры"
        subtitle="Поиск и фильтрация аккаунтов"
      >
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-3">
          <div>
            <label className="text-sm font-medium text-gray-700">Поиск по имени или email</label>
            <div className="relative mt-1">
              <Search className="absolute left-2 top-1/2 h-4 w-4 -translate-y-1/2 text-gray-400" />
              <input
                type="text"
                placeholder="Введите текст..."
                value={searchTerm}
                onChange={(e) => setSearchTerm(e.target.value)}
                className="w-full pl-8 pr-3 py-2 rounded-lg border border-border text-sm"
              />
            </div>
          </div>

          <div>
            <label className="text-sm font-medium text-gray-700">Статус аккаунта</label>
            <select
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value as 'all' | 'active' | 'inactive')}
              className="w-full mt-1 px-3 py-2 rounded-lg border border-border text-sm"
            >
              <option value="all">Все</option>
              <option value="active">Активные</option>
              <option value="inactive">Неактивные</option>
            </select>
          </div>

          <div>
            <label className="text-sm font-medium text-gray-700">Статус VPN</label>
            <select
              value={vpnStatusFilter}
              onChange={(e) => setVpnStatusFilter(e.target.value as 'all' | 'online' | 'offline')}
              className="w-full mt-1 px-3 py-2 rounded-lg border border-border text-sm"
            >
              <option value="all">Все</option>
              <option value="online">Online</option>
              <option value="offline">Offline</option>
            </select>
          </div>
        </div>
      </SectionCard>

      <SectionCard
        title="Список аккаунтов"
        subtitle={`Всего: ${accountsQuery.data?.length ?? 0}, найдено: ${filteredAccounts.length}`}
        action={
          <ActionButton variant="ghost" onClick={() => void accountsQuery.refetch()}>
            Обновить
          </ActionButton>
        }
      >
        <div className="overflow-x-auto">
          <table className="min-w-full text-sm">
            <thead>
              <tr className="text-left text-gray-500">
                <th className="pb-2">Пользователь</th>
                <th className="pb-2">Email</th>
                <th className="pb-2">Статус</th>
                <th className="pb-2">VPN</th>
                <th className="pb-2">Создан</th>
                <th className="pb-2 text-right">Действия</th>
              </tr>
            </thead>
            <tbody>
              {filteredAccounts.map((account: Account) => (
                <tr key={account.id} className="border-t border-border/60">
                  <td className="py-2 font-medium">{account.username}</td>
                  <td className="py-2 text-gray-600">{account.email}</td>
                  <td className="py-2">
                    <StatusBadge
                      label={account.status === 'active' ? 'Активен' : 'Неактивен'}
                      variant={account.status === 'active' ? 'online' : 'offline'}
                    />
                  </td>
                  <td className="py-2">
                    <StatusBadge
                      label={account.vpnStatus === 'online' ? 'Online' : 'Offline'}
                      variant={account.vpnStatus === 'online' ? 'online' : 'offline'}
                    />
                  </td>
                  <td className="py-2 text-xs text-gray-500">{new Date(account.createdAt).toLocaleDateString('ru-RU')}</td>
                  <td className="py-2 text-right">
                    <div className="flex justify-end gap-2">
                      <button
                        onClick={() => navigate(`/accounts/${account.id}`)}
                        className="inline-flex items-center justify-center rounded-md p-2 text-accent transition hover:bg-accent/10"
                        title="Просмотреть"
                      >
                        <Eye className="h-4 w-4" />
                      </button>
                      <button
                        onClick={() => void handleDownload(account.id, account.username)}
                        className="inline-flex items-center justify-center rounded-md p-2 text-blue-600 transition hover:bg-blue-50"
                        title="Скачать конфиг"
                      >
                        <Download className="h-4 w-4" />
                      </button>
                      <button
                        onClick={() => setPendingDeleteAccount(account)}
                        disabled={deleteMutation.isPending}
                        className="inline-flex items-center justify-center rounded-md p-2 text-rose-600 transition hover:bg-rose-50 disabled:cursor-not-allowed disabled:opacity-60"
                        title="Удалить"
                      >
                        <Trash2 className="h-4 w-4" />
                      </button>
                    </div>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
          {!accountsQuery.isLoading && (filteredAccounts?.length ?? 0) === 0 ? (
            <p className="pt-3 text-sm text-gray-500">Аккаунты не найдены.</p>
          ) : null}
        </div>
      </SectionCard>

      {isCreateModalOpen && (
        <CreateAccountModal
          onClose={() => setIsCreateModalOpen(false)}
          onSuccess={() => {
            setIsCreateModalOpen(false);
            setToast({ type: 'success', message: 'Аккаунт создан успешно' });
            void accountsQuery.refetch();
          }}
          onError={(error) => {
            setToast({ type: 'error', message: error instanceof Error ? error.message : 'Ошибка' });
          }}
        />
      )}

      {pendingDeleteAccount && (
        <ConfirmModal
          title="Удалить аккаунт"
          description={`Аккаунт ${pendingDeleteAccount.username} будет удален без возможности восстановления.`}
          confirmText="Удалить"
          danger
          isPending={deleteMutation.isPending}
          onConfirm={() => void handleDelete(pendingDeleteAccount.id)}
          onCancel={() => setPendingDeleteAccount(null)}
        />
      )}
    </section>
  );
}
