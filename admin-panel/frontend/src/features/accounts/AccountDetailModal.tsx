import { useState } from 'react';
import { X, Download, RotateCw } from 'lucide-react';
import { ActionButton } from '@/components/ui/ActionButton';
import { StatusBadge } from '@/components/ui/StatusBadge';
import { useAccountDetail, useAccountHistory, useResetPassword, useDownloadVpnConfig } from './hooks';

type Props = {
  accountId: string;
  onClose: () => void;
  onPasswordReset: () => void;
};

export function AccountDetailModal({ accountId, onClose, onPasswordReset }: Props) {
  const [activeTab, setActiveTab] = useState<'vpn' | 'rdp' | 'password'>('vpn');
  const accountQuery = useAccountDetail(accountId);
  const historyQuery = useAccountHistory(accountId);
  const resetPasswordMutation = useResetPassword();
  const downloadMutation = useDownloadVpnConfig();
  const account = accountQuery.data;
  const history = historyQuery.data;

  const handleResetPassword = async () => {
    if (!confirm('Вы уверены? Новый пароль будет отправлен пользователю.')) return;
    try {
      await resetPasswordMutation.mutateAsync(accountId);
      onPasswordReset();
    } catch (error) {
      console.error('Error resetting password:', error);
    }
  };

  const handleDownloadConfig = async () => {
    try {
      const configContent = await downloadMutation.mutateAsync(accountId);
      const element = document.createElement('a');
      element.setAttribute('href', 'data:text/plain;charset=utf-8,' + encodeURIComponent(configContent));
      element.setAttribute('download', `vpn-${account?.username}.conf`);
      element.style.display = 'none';
      document.body.appendChild(element);
      element.click();
      document.body.removeChild(element);
    } catch (error) {
      console.error('Error downloading config:', error);
    }
  };

  if (!account) return null;

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
      <div className="relative w-full max-w-2xl max-h-[80vh] rounded-2xl bg-white shadow-xl overflow-hidden flex flex-col">
        <div className="flex items-center justify-between border-b border-border p-6">
          <div>
            <h2 className="font-display text-2xl font-bold">{account.username}</h2>
            <p className="text-sm text-gray-600 mt-1">{account.email}</p>
          </div>
          <button onClick={onClose} className="text-gray-400 hover:text-gray-600">
            <X className="h-6 w-6" />
          </button>
        </div>

        <div className="flex-1 overflow-y-auto">
          <div className="border-b border-border p-6">
            <div className="grid grid-cols-2 gap-4">
              <div>
                <p className="text-xs text-gray-500">Статус</p>
                <p className="mt-1">
                  <StatusBadge
                    label={account.status === 'active' ? 'Активен' : 'Неактивен'}
                    variant={account.status === 'active' ? 'online' : 'offline'}
                  />
                </p>
              </div>
              <div>
                <p className="text-xs text-gray-500">VPN статус</p>
                <p className="mt-1">
                  <StatusBadge
                    label={account.vpnStatus === 'online' ? 'Online' : 'Offline'}
                    variant={account.vpnStatus === 'online' ? 'online' : 'offline'}
                  />
                </p>
              </div>
              <div>
                <p className="text-xs text-gray-500">VPN IP</p>
                <p className="mt-1 font-mono text-sm">{account.vpnIp || '-'}</p>
              </div>
              <div>
                <p className="text-xs text-gray-500">Создан</p>
                <p className="mt-1 text-sm">{new Date(account.createdAt).toLocaleString('ru-RU')}</p>
              </div>
            </div>
          </div>

          <div className="border-b border-border">
            <div className="flex gap-0">
              {(['vpn', 'rdp', 'password'] as const).map((tab) => (
                <button
                  key={tab}
                  onClick={() => setActiveTab(tab)}
                  className={`flex-1 px-4 py-3 text-sm font-medium transition ${
                    activeTab === tab
                      ? 'border-b-2 border-accent text-accent'
                      : 'text-gray-600 hover:text-gray-900'
                  }`}
                >
                  {tab === 'vpn' && 'История VPN'}
                  {tab === 'rdp' && 'История RDP'}
                  {tab === 'password' && 'Смена пароля'}
                </button>
              ))}
            </div>
          </div>

          <div className="p-6">
            {activeTab === 'vpn' && (
              <div className="space-y-2">
                <h4 className="font-medium text-gray-900">Подключения VPN</h4>
                <div className="overflow-x-auto">
                  <table className="w-full text-xs">
                    <thead>
                      <tr className="text-gray-500">
                        <th className="text-left pb-2">Время</th>
                        <th className="text-left pb-2">Действие</th>
                        <th className="text-left pb-2">IP адрес</th>
                      </tr>
                    </thead>
                    <tbody>
                      {(history?.vpn ?? []).length > 0 ? (
                        history?.vpn.map((entry) => (
                          <tr key={entry.id} className="border-t border-border/50">
                            <td className="py-2">{new Date(entry.timestamp).toLocaleString('ru-RU')}</td>
                            <td className="py-2">{entry.action}</td>
                            <td className="py-2 font-mono">{entry.ipAddress}</td>
                          </tr>
                        ))
                      ) : (
                        <tr>
                          <td colSpan={3} className="py-4 text-center text-gray-500">
                            Нет данных
                          </td>
                        </tr>
                      )}
                    </tbody>
                  </table>
                </div>
              </div>
            )}

            {activeTab === 'rdp' && (
              <div className="space-y-2">
                <h4 className="font-medium text-gray-900">RDP сессии</h4>
                <div className="overflow-x-auto">
                  <table className="w-full text-xs">
                    <thead>
                      <tr className="text-gray-500">
                        <th className="text-left pb-2">Пользователь</th>
                        <th className="text-left pb-2">IP адрес</th>
                        <th className="text-left pb-2">Подключено</th>
                        <th className="text-left pb-2">Длительность</th>
                      </tr>
                    </thead>
                    <tbody>
                      {(history?.rdp ?? []).length > 0 ? (
                        history?.rdp.map((entry) => (
                          <tr key={entry.id} className="border-t border-border/50">
                            <td className="py-2">{entry.user}</td>
                            <td className="py-2 font-mono">{entry.ipAddress}</td>
                            <td className="py-2">{new Date(entry.connectedAt).toLocaleString('ru-RU')}</td>
                            <td className="py-2">{entry.duration ? `${Math.round(entry.duration / 60)} мин` : '-'}</td>
                          </tr>
                        ))
                      ) : (
                        <tr>
                          <td colSpan={4} className="py-4 text-center text-gray-500">
                            Нет данных
                          </td>
                        </tr>
                      )}
                    </tbody>
                  </table>
                </div>
              </div>
            )}

            {activeTab === 'password' && (
              <div className="space-y-4">
                <div>
                  <h4 className="font-medium text-gray-900 mb-3">История изменений пароля</h4>
                  <div className="overflow-x-auto">
                    <table className="w-full text-xs">
                      <thead>
                        <tr className="text-gray-500">
                          <th className="text-left pb-2">Дата</th>
                          <th className="text-left pb-2">Изменено кем</th>
                        </tr>
                      </thead>
                      <tbody>
                        {(history?.password ?? []).length > 0 ? (
                          history?.password.map((entry) => (
                            <tr key={entry.id} className="border-t border-border/50">
                              <td className="py-2">{new Date(entry.changedAt).toLocaleString('ru-RU')}</td>
                              <td className="py-2">{entry.changedBy}</td>
                            </tr>
                          ))
                        ) : (
                          <tr>
                            <td colSpan={2} className="py-4 text-center text-gray-500">
                              Нет данных
                            </td>
                          </tr>
                        )}
                      </tbody>
                    </table>
                  </div>
                </div>

                <div className="pt-4 border-t border-border">
                  <p className="text-sm text-gray-600 mb-3">Сбросить пароль пользователю:</p>
                  <ActionButton
                    onClick={handleResetPassword}
                    disabled={resetPasswordMutation.isPending}
                    variant="danger"
                    className="w-full"
                  >
                    <RotateCw className="mr-2 h-4 w-4" />
                    {resetPasswordMutation.isPending ? 'Сброс...' : 'Сбросить пароль'}
                  </ActionButton>
                </div>
              </div>
            )}
          </div>
        </div>

        <div className="border-t border-border p-6 flex gap-2">
          <ActionButton onClick={handleDownloadConfig} disabled={downloadMutation.isPending}>
            <Download className="mr-2 h-4 w-4" />
            Скачать VPN конфиг
          </ActionButton>
          <ActionButton variant="ghost" onClick={onClose} className="flex-1">
            Закрыть
          </ActionButton>
        </div>
      </div>
    </div>
  );
}
