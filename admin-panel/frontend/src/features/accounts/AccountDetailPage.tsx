import { useState } from 'react';
import { ArrowLeft, Download, RotateCw } from 'lucide-react';
import { useNavigate, useParams } from 'react-router-dom';
import { ActionButton } from '@/components/ui/ActionButton';
import { ConfirmModal } from '@/components/ui/ConfirmModal';
import { SectionCard } from '@/components/ui/SectionCard';
import { StatusBadge } from '@/components/ui/StatusBadge';
import { useAccountDetail, useAccountHistory, useDownloadVpnConfig, useResetPassword } from './hooks';

export function AccountDetailPage() {
  const { accountId = '' } = useParams();
  const navigate = useNavigate();
  const [activeTab, setActiveTab] = useState<'vpn' | 'rdp' | 'password'>('vpn');
  const [customPassword, setCustomPassword] = useState('');
  const [generatedPassword, setGeneratedPassword] = useState<string | null>(null);
  const [isConfirmOpen, setIsConfirmOpen] = useState(false);

  const accountQuery = useAccountDetail(accountId);
  const historyQuery = useAccountHistory(accountId);
  const resetPasswordMutation = useResetPassword();
  const downloadMutation = useDownloadVpnConfig();

  const account = accountQuery.data;
  const history = historyQuery.data;

  const handleDownloadConfig = async () => {
    if (!account) return;
    try {
      const configContent = await downloadMutation.mutateAsync(accountId);
      const element = document.createElement('a');
      element.setAttribute('href', 'data:text/plain;charset=utf-8,' + encodeURIComponent(configContent));
      const safeName = account.username.toLowerCase().replace(/[^a-z0-9_-]/g, '').slice(0, 20) || account.id.slice(0, 8);
      element.setAttribute('download', `wg-${safeName}.conf`);
      element.style.display = 'none';
      document.body.appendChild(element);
      element.click();
      document.body.removeChild(element);
    } catch (error) {
      console.error('Error downloading config:', error);
    }
  };

  const submitResetPassword = async () => {
    try {
      const result = await resetPasswordMutation.mutateAsync({
        id: accountId,
        password: customPassword.trim() || undefined
      });
      setGeneratedPassword(result.password);
      if (customPassword.trim()) {
        setCustomPassword('');
      }
    } catch (error) {
      console.error('Error resetting password:', error);
    } finally {
      setIsConfirmOpen(false);
    }
  };

  if (accountQuery.isLoading) {
    return <p className="text-gray-600">Загрузка карточки аккаунта...</p>;
  }

  if (!account) {
    return (
      <div className="space-y-4">
        <p className="rounded-xl border border-rose-200 bg-rose-50 p-3 text-rose-700">Аккаунт не найден.</p>
        <ActionButton variant="ghost" onClick={() => navigate('/accounts')}>
          Назад к списку
        </ActionButton>
      </div>
    );
  }

  return (
    <section className="space-y-6">
      <header className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <button
            onClick={() => navigate('/accounts')}
            className="inline-flex items-center gap-2 text-sm text-gray-600 hover:text-gray-900"
          >
            <ArrowLeft className="h-4 w-4" />
            Назад к аккаунтам
          </button>
          <h2 className="mt-2 font-display text-3xl font-bold">{account.username}</h2>
          <p className="mt-1 text-gray-600">{account.email}</p>
        </div>
        <ActionButton onClick={handleDownloadConfig} disabled={downloadMutation.isPending}>
          <Download className="mr-2 h-4 w-4" />
          Скачать VPN конфиг
        </ActionButton>
      </header>

      <SectionCard title="Параметры аккаунта" subtitle="Текущий статус и сетевые параметры">
        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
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
      </SectionCard>

      <SectionCard title="История и пароль" subtitle="VPN/RDP история и управление паролем">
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
                {tab === 'password' && 'Сброс пароля'}
              </button>
            ))}
          </div>
        </div>

        <div className="pt-4">
          {activeTab === 'vpn' && (
            <div className="overflow-x-auto">
              <table className="w-full text-xs">
                <thead>
                  <tr className="text-gray-500">
                    <th className="pb-2 text-left">Время</th>
                    <th className="pb-2 text-left">Действие</th>
                    <th className="pb-2 text-left">IP адрес</th>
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
          )}

          {activeTab === 'rdp' && (
            <div className="overflow-x-auto">
              <table className="w-full text-xs">
                <thead>
                  <tr className="text-gray-500">
                    <th className="pb-2 text-left">Пользователь</th>
                    <th className="pb-2 text-left">IP адрес</th>
                    <th className="pb-2 text-left">Подключено</th>
                    <th className="pb-2 text-left">Длительность</th>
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
          )}

          {activeTab === 'password' && (
            <div className="space-y-4">
              <div>
                <label className="block text-sm font-medium text-gray-700">Новый пароль (опционально)</label>
                <input
                  type="text"
                  value={customPassword}
                  onChange={(e) => setCustomPassword(e.target.value)}
                  placeholder="Оставьте пусто для генерации системой"
                  className="mt-1 w-full rounded-lg border border-border px-3 py-2 text-sm focus:border-accent focus:outline-none"
                />
                <p className="mt-1 text-xs text-gray-500">
                  Если поле пустое, пароль сгенерирует система и покажет его после сброса.
                </p>
              </div>

              <ActionButton
                onClick={() => setIsConfirmOpen(true)}
                disabled={resetPasswordMutation.isPending}
                variant="danger"
                className="w-full"
              >
                <RotateCw className="mr-2 h-4 w-4" />
                {resetPasswordMutation.isPending ? 'Сброс...' : 'Сбросить пароль'}
              </ActionButton>

              {generatedPassword && (
                <div className="rounded-lg border border-emerald-200 bg-emerald-50 p-3 text-sm text-emerald-800">
                  Новый пароль: <span className="font-mono font-semibold">{generatedPassword}</span>
                </div>
              )}

              <div>
                <h4 className="mb-2 font-medium text-gray-900">История изменений</h4>
                <div className="overflow-x-auto">
                  <table className="w-full text-xs">
                    <thead>
                      <tr className="text-gray-500">
                        <th className="pb-2 text-left">Дата</th>
                        <th className="pb-2 text-left">Изменено кем</th>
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
            </div>
          )}
        </div>
      </SectionCard>

      {isConfirmOpen && (
        <ConfirmModal
          title="Подтвердите сброс пароля"
          description={
            customPassword.trim()
              ? 'Новый пароль будет установлен вручную из введенного значения.'
              : 'Пароль будет сгенерирован системой и показан после сброса.'
          }
          confirmText="Сбросить пароль"
          danger
          isPending={resetPasswordMutation.isPending}
          onConfirm={() => void submitResetPassword()}
          onCancel={() => setIsConfirmOpen(false)}
        />
      )}
    </section>
  );
}
