import { useMemo, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { ActionButton } from '@/components/ui/ActionButton';
import { SectionCard } from '@/components/ui/SectionCard';
import { StatusBadge } from '@/components/ui/StatusBadge';
import {
  addVpnClient,
  controlVpn,
  deleteVpnClient,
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
  const [clientName, setClientName] = useState('');
  const [clientIp, setClientIp] = useState('10.9.0.50');
  const [deleteKey, setDeleteKey] = useState('');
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

  const addMutation = useMutation({
    mutationFn: addVpnClient,
    onSuccess: (result) => {
      setNotice({ type: result.success ? 'success' : 'error', message: result.message });
      setClientName('');
      void queryClient.invalidateQueries({ queryKey: ['vpn', 'clients'] });
    },
    onError: (error) => {
      setNotice({ type: 'error', message: error instanceof Error ? error.message : 'Add VPN client failed' });
    }
  });

  const deleteMutation = useMutation({
    mutationFn: deleteVpnClient,
    onSuccess: (result) => {
      setNotice({ type: result.success ? 'success' : 'error', message: result.message });
      setDeleteKey('');
      void queryClient.invalidateQueries({ queryKey: ['vpn', 'clients'] });
    },
    onError: (error) => {
      setNotice({ type: 'error', message: error instanceof Error ? error.message : 'Delete VPN client failed' });
    }
  });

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

      <div className="grid grid-cols-1 gap-4 xl:grid-cols-3">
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

        <SectionCard title="Добавить клиента" subtitle="Создает ключи и добавляет peer на сервере">
          <form
            className="space-y-3"
            onSubmit={(event) => {
              event.preventDefault();
              addMutation.mutate({ name: clientName.trim(), ip: clientIp.trim() });
            }}
          >
            <input
              className="w-full rounded-lg border border-border px-3 py-2 text-sm"
              placeholder="Имя клиента"
              value={clientName}
              onChange={(event) => setClientName(event.target.value)}
              required
            />
            <input
              className="w-full rounded-lg border border-border px-3 py-2 text-sm"
              placeholder="IP (например 10.9.0.50)"
              value={clientIp}
              onChange={(event) => setClientIp(event.target.value)}
              required
            />
            <ActionButton type="submit" disabled={addMutation.isPending}>Создать клиента</ActionButton>
          </form>
        </SectionCard>

        <SectionCard title="Удалить клиента" subtitle="Backend требует полный public key">
          <form
            className="space-y-3"
            onSubmit={(event) => {
              event.preventDefault();
              deleteMutation.mutate(deleteKey.trim());
            }}
          >
            <input
              className="w-full rounded-lg border border-border px-3 py-2 text-sm"
              placeholder="Полный public key"
              value={deleteKey}
              onChange={(event) => setDeleteKey(event.target.value)}
              required
            />
            <ActionButton variant="danger" type="submit" disabled={deleteMutation.isPending}>Удалить по ключу</ActionButton>
          </form>
        </SectionCard>
      </div>

      <SectionCard
        title="Клиенты VPN"
        subtitle={`Всего: ${clientsQuery.data?.length ?? 0}, online: ${onlineClients}`}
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
              {(clientsQuery.data ?? []).map((client: VPNClient) => (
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
          {!clientsQuery.isLoading && (clientsQuery.data?.length ?? 0) === 0 ? <p className="pt-3 text-sm text-gray-500">Клиенты не найдены.</p> : null}
        </div>
      </SectionCard>
    </section>
  );
}
