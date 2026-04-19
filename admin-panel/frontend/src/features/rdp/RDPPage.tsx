import { useMemo, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Search } from 'lucide-react';
import { ActionButton } from '@/components/ui/ActionButton';
import { SectionCard } from '@/components/ui/SectionCard';
import { StatusBadge } from '@/components/ui/StatusBadge';
import { controlRdp, getRdpSessions, getRdpStatus, getRdpUsers, type RDPUser, type RDPSession } from '@/features/rdp/api';

type Notice = {
  type: 'success' | 'error';
  message: string;
} | null;

export function RDPPage() {
  const queryClient = useQueryClient();
  const [notice, setNotice] = useState<Notice>(null);
  const [sessionsSearchTerm, setSessionsSearchTerm] = useState('');
  const [usersSearchTerm, setUsersSearchTerm] = useState('');

  const statusQuery = useQuery({ queryKey: ['rdp', 'status'], queryFn: getRdpStatus, refetchInterval: 15_000 });
  const sessionsQuery = useQuery({ queryKey: ['rdp', 'sessions'], queryFn: getRdpSessions, refetchInterval: 15_000 });
  const usersQuery = useQuery({ queryKey: ['rdp', 'users'], queryFn: getRdpUsers, refetchInterval: 20_000 });

  const filteredSessions = useMemo(() => {
    if (!sessionsSearchTerm) return sessionsQuery.data ?? [];
    const term = sessionsSearchTerm.toLowerCase();
    return (sessionsQuery.data ?? []).filter(session =>
      session.user.toLowerCase().includes(term) ||
      session.ip.toLowerCase().includes(term)
    );
  }, [sessionsQuery.data, sessionsSearchTerm]);

  const filteredUsers = useMemo(() => {
    if (!usersSearchTerm) return usersQuery.data ?? [];
    const term = usersSearchTerm.toLowerCase();
    return (usersQuery.data ?? []).filter(user =>
      user.username.toLowerCase().includes(term) ||
      user.group.toLowerCase().includes(term)
    );
  }, [usersQuery.data, usersSearchTerm]);

  const controlMutation = useMutation({
    mutationFn: (action: 'start' | 'stop' | 'restart') => controlRdp(action),
    onSuccess: (result) => {
      setNotice({ type: result.success ? 'success' : 'error', message: result.message });
      void queryClient.invalidateQueries({ queryKey: ['rdp'] });
    },
    onError: (error) => {
      setNotice({ type: 'error', message: error instanceof Error ? error.message : 'RDP action failed' });
    }
  });

  return (
    <section className="space-y-6">
      <header>
        <h2 className="font-display text-3xl font-bold">RDP Management</h2>
        <p className="mt-2 text-gray-600">Управление xRDP-сервисом, активными сессиями и пользователями.</p>
      </header>

      {notice ? (
        <div className={notice.type === 'success' ? 'rounded-xl border border-emerald-200 bg-emerald-50 p-3 text-emerald-700' : 'rounded-xl border border-rose-200 bg-rose-50 p-3 text-rose-700'}>
          {notice.message}
        </div>
      ) : null}

      <SectionCard
        title="Состояние RDP"
        subtitle="Операции управления применяются к сервису xrdp"
        action={
          <StatusBadge
            label={statusQuery.data?.status === 'online' ? 'ONLINE' : 'OFFLINE'}
            variant={statusQuery.data?.status === 'online' ? 'online' : 'offline'}
          />
        }
      >
        <div className="mb-4 text-sm text-gray-500">Сервис: {statusQuery.data?.service ?? 'xrdp'}</div>
        <div className="flex flex-wrap gap-2">
          <ActionButton disabled={controlMutation.isPending} onClick={() => controlMutation.mutate('start')}>Start</ActionButton>
          <ActionButton variant="ghost" disabled={controlMutation.isPending} onClick={() => controlMutation.mutate('restart')}>Restart</ActionButton>
          <ActionButton variant="danger" disabled={controlMutation.isPending} onClick={() => controlMutation.mutate('stop')}>Stop</ActionButton>
        </div>
      </SectionCard>

      <div className="grid grid-cols-1 gap-4 xl:grid-cols-2">
        <SectionCard
          title="Активные RDP-сессии"
          subtitle={`Всего: ${sessionsQuery.data?.length ?? 0}, найдено: ${filteredSessions.length}`}
          action={<ActionButton variant="ghost" onClick={() => void queryClient.invalidateQueries({ queryKey: ['rdp', 'sessions'] })}>Обновить</ActionButton>}
        >
          <div className="mb-4">
            <div className="relative">
              <Search className="absolute left-2 top-1/2 h-4 w-4 -translate-y-1/2 text-gray-400" />
              <input
                type="text"
                placeholder="Поиск по пользователю или IP..."
                value={sessionsSearchTerm}
                onChange={(e) => setSessionsSearchTerm(e.target.value)}
                className="w-full pl-8 pr-3 py-2 rounded-lg border border-border text-sm"
              />
            </div>
          </div>
          <div className="overflow-x-auto">
            <table className="min-w-full text-sm">
              <thead>
                <tr className="text-left text-gray-500">
                  <th className="pb-2">User</th>
                  <th className="pb-2">Terminal</th>
                  <th className="pb-2">IP</th>
                  <th className="pb-2">Connected</th>
                  <th className="pb-2">Status</th>
                </tr>
              </thead>
              <tbody>
                {filteredSessions.map((session: RDPSession, index) => (
                  <tr key={`${session.user}-${session.terminal}-${index}`} className="border-t border-border/60">
                    <td className="py-2">{session.user}</td>
                    <td className="py-2">{session.terminal}</td>
                    <td className="py-2">{session.ip}</td>
                    <td className="py-2">{session.connected}</td>
                    <td className="py-2"><StatusBadge label={session.status} variant="active" /></td>
                  </tr>
                ))}
              </tbody>
            </table>
            {!sessionsQuery.isLoading && (filteredSessions?.length ?? 0) === 0 ? <p className="pt-3 text-sm text-gray-500">RDP-сессии не найдены.</p> : null}
          </div>
        </SectionCard>

        <SectionCard
          title="Пользователи RDP"
          subtitle={`Всего: ${usersQuery.data?.length ?? 0}, найдено: ${filteredUsers.length}`}
          action={<ActionButton variant="ghost" onClick={() => void queryClient.invalidateQueries({ queryKey: ['rdp', 'users'] })}>Обновить</ActionButton>}
        >
          <div className="mb-4">
            <div className="relative">
              <Search className="absolute left-2 top-1/2 h-4 w-4 -translate-y-1/2 text-gray-400" />
              <input
                type="text"
                placeholder="Поиск по пользователю или группе..."
                value={usersSearchTerm}
                onChange={(e) => setUsersSearchTerm(e.target.value)}
                className="w-full pl-8 pr-3 py-2 rounded-lg border border-border text-sm"
              />
            </div>
          </div>
          <div className="overflow-x-auto">
            <table className="min-w-full text-sm">
              <thead>
                <tr className="text-left text-gray-500">
                  <th className="pb-2">Username</th>
                  <th className="pb-2">Group</th>
                  <th className="pb-2">Last Login</th>
                  <th className="pb-2">Status</th>
                </tr>
              </thead>
              <tbody>
                {filteredUsers.map((user: RDPUser) => (
                  <tr key={user.username} className="border-t border-border/60">
                    <td className="py-2">{user.username}</td>
                    <td className="py-2">{user.group}</td>
                    <td className="py-2">{user.lastLogin}</td>
                    <td className="py-2"><StatusBadge label={user.status} variant="active" /></td>
                  </tr>
                ))}
              </tbody>
            </table>
            {!usersQuery.isLoading && (filteredUsers?.length ?? 0) === 0 ? <p className="pt-3 text-sm text-gray-500">Пользователи не найдены.</p> : null}
          </div>
        </SectionCard>
      </div>
    </section>
  );
}
