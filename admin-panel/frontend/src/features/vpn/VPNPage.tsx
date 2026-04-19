import { useMemo, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Search } from 'lucide-react';
import { ActionButton } from '@/components/ui/ActionButton';
import { SectionCard } from '@/components/ui/SectionCard';
import { StatusBadge } from '@/components/ui/StatusBadge';
import {
  controlVpn,
  getVpnClients,
  getVpnStatus,
  type VPNClient
} from '@/features/vpn/api';

type Notice = {
  type: 'success' | 'error';
  message: string;
} | null;

export function VPNPage() {
  const queryClient = useQueryClient();
  const [searchTerm, setSearchTerm] = useState('');
  const [statusFilter, setStatusFilter] = useState<'all' | 'online' | 'offline'>('all');
  const [notice, setNotice] = useState<Notice>(null);

  const statusQuery = useQuery({ queryKey: ['vpn', 'status'], queryFn: getVpnStatus, refetchInterval: 15_000 });
  const clientsQuery = useQuery({ queryKey: ['vpn', 'clients'], queryFn: getVpnClients, refetchInterval: 15_000 });

  const controlMutation = useMutation({
    mutationFn: (action: 'start' | 'stop' | 'restart') => controlVpn(action),
    onSuccess: (result) => {
      setNotice({ type: result.success ? 'success' : 'error', message: result.message });
      void queryClient.invalidateQueries({ queryKey: ['vpn'] });
    },
    onError: (error) => {
      setNotice({ type: 'error', message: error instanceof Error ? error.message : 'VPN action failed' });
    }
  });

  const filteredClients = useMemo(() => {
    let filtered = clientsQuery.data ?? [];
    
    if (searchTerm) {
      const term = searchTerm.toLowerCase();
      filtered = filtered.filter(client => 
        client.name.toLowerCase().includes(term) || 
        client.ip.toLowerCase().includes(term)
      );
    }
    
    if (statusFilter !== 'all') {
      filtered = filtered.filter(client => client.status === statusFilter);
    }
    
    return filtered;
  }, [clientsQuery.data, searchTerm, statusFilter]);

  const onlineClients = useMemo(
    () => (clientsQuery.data ?? []).filter((client) => client.status === 'online').length,
    [clientsQuery.data]
  );

  return (
    <section className="space-y-6">
      <header>
        <h2 className="font-display text-3xl font-bold">VPN Management</h2>
        <p className="mt-2 text-gray-600">Управление сервисом WireGuard, клиентами и подключениями.</p>
      </header>

      {notice ? (
        <div className={notice.type === 'success' ? 'rounded-xl border border-emerald-200 bg-emerald-50 p-3 text-emerald-700' : 'rounded-xl border border-rose-200 bg-rose-50 p-3 text-rose-700'}>
          {notice.message}
        </div>
      ) : null}

      <div className="grid grid-cols-1 gap-4 xl:grid-cols-2">
        <SectionCard
          title="Состояние VPN"
          subtitle="Статус обновляется автоматически"
          action={
            <StatusBadge
              label={statusQuery.data?.status === 'online' ? 'ONLINE' : 'OFFLINE'}
              variant={statusQuery.data?.status === 'online' ? 'online' : 'offline'}
            />
          }
        >
          <div className="mb-4 text-sm text-gray-500">Сервис: {statusQuery.data?.service ?? 'wg-quick@wg0'}</div>
          <div className="flex flex-wrap gap-2">
            <ActionButton disabled={controlMutation.isPending} onClick={() => controlMutation.mutate('start')}>Start</ActionButton>
            <ActionButton variant="ghost" disabled={controlMutation.isPending} onClick={() => controlMutation.mutate('restart')}>Restart</ActionButton>
            <ActionButton variant="danger" disabled={controlMutation.isPending} onClick={() => controlMutation.mutate('stop')}>Stop</ActionButton>
          </div>
        </SectionCard>

        <SectionCard title="Фильтры клиентов" subtitle="Поиск и фильтрация по статусу">
          <div className="space-y-3">
            <div>
              <label className="text-sm font-medium text-gray-700">Поиск по имени или IP</label>
              <div className="relative mt-1">
                <Search className="absolute left-2 top-1/2 h-4 w-4 -translate-y-1/2 text-gray-400" />
                <input
                  type="text"
                  placeholder="Введите имя или IP..."
                  value={searchTerm}
                  onChange={(e) => setSearchTerm(e.target.value)}
                  className="w-full pl-8 pr-3 py-2 rounded-lg border border-border text-sm"
                />
              </div>
            </div>
            <div>
              <label className="text-sm font-medium text-gray-700">Статус VPN</label>
              <select
                value={statusFilter}
                onChange={(e) => setStatusFilter(e.target.value as 'all' | 'online' | 'offline')}
                className="w-full mt-1 px-3 py-2 rounded-lg border border-border text-sm"
              >
                <option value="all">Все клиенты</option>
                <option value="online">Online</option>
                <option value="offline">Offline</option>
              </select>
            </div>
            <p className="text-xs text-gray-500">Найдено клиентов: <strong>{filteredClients.length}</strong></p>
          </div>
        </SectionCard>
      </div>

      <SectionCard
        title="Клиенты VPN"
        subtitle={`Всего: ${clientsQuery.data?.length ?? 0}, отфильтровано: ${filteredClients.length}, online: ${onlineClients}`}
        action={<ActionButton variant="ghost" onClick={() => void queryClient.invalidateQueries({ queryKey: ['vpn', 'clients'] })}>Обновить</ActionButton>}
      >
        <div className="overflow-x-auto">
          <table className="min-w-full text-sm">
            <thead>
              <tr className="text-left text-gray-500">
                <th className="pb-2">Клиент</th>
                <th className="pb-2">IP</th>
                <th className="pb-2">Endpoint</th>
                <th className="pb-2">Handshake</th>
                <th className="pb-2">Трафик</th>
                <th className="pb-2">Статус</th>
              </tr>
            </thead>
            <tbody>
              {filteredClients.map((client: VPNClient) => (
                <tr key={`${client.name}-${client.ip}`} className="border-t border-border/60">
                  <td className="py-2">
                    <div className="font-medium">{client.name}</div>
                    <div className="text-xs text-gray-500">{client.publicKey}</div>
                  </td>
                  <td className="py-2">{client.ip}</td>
                  <td className="py-2">{client.endpoint}</td>
                  <td className="py-2">{client.lastHandshake}</td>
                  <td className="py-2">{client.rxTx}</td>
                  <td className="py-2">
                    <StatusBadge label={client.status} variant={client.status === 'online' ? 'online' : 'offline'} />
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
          {!clientsQuery.isLoading && (filteredClients?.length ?? 0) === 0 ? <p className="pt-3 text-sm text-gray-500">Клиенты не найдены.</p> : null}
        </div>
      </SectionCard>
    </section>
  );
}
