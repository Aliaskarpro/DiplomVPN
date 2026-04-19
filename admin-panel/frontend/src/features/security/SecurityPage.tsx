import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { ActionButton } from '@/components/ui/ActionButton';
import { SectionCard } from '@/components/ui/SectionCard';
import { StatusBadge } from '@/components/ui/StatusBadge';
import {
  getBannedIps,
  getFail2banStats,
  getFirewallRules,
  getFirewallStats,
  type BannedIp,
  type FirewallRule,
  unbanIp
} from '@/features/security/api';

type Notice = {
  type: 'success' | 'error';
  message: string;
} | null;

export function SecurityPage() {
  const queryClient = useQueryClient();
  const [manualIp, setManualIp] = useState('');
  const [notice, setNotice] = useState<Notice>(null);

  const fail2banQuery = useQuery({ queryKey: ['security', 'fail2ban'], queryFn: getFail2banStats, refetchInterval: 20_000 });
  const firewallStatsQuery = useQuery({ queryKey: ['security', 'firewall-stats'], queryFn: getFirewallStats, refetchInterval: 20_000 });
  const bannedIpsQuery = useQuery({ queryKey: ['security', 'banned-ips'], queryFn: getBannedIps, refetchInterval: 20_000 });
  const firewallRulesQuery = useQuery({ queryKey: ['security', 'firewall-rules'], queryFn: getFirewallRules, refetchInterval: 30_000 });

  const unbanMutation = useMutation({
    mutationFn: unbanIp,
    onSuccess: (result) => {
      setNotice({ type: result.success ? 'success' : 'error', message: result.message });
      setManualIp('');
      void queryClient.invalidateQueries({ queryKey: ['security'] });
    },
    onError: (error) => {
      setNotice({ type: 'error', message: error instanceof Error ? error.message : 'Unban failed' });
    }
  });

  return (
    <section className="space-y-6">
      <header>
        <h2 className="font-display text-3xl font-bold">Security</h2>
        <p className="mt-2 text-gray-600">Мониторинг fail2ban, firewall и управление блокировками IP.</p>
      </header>

      {notice ? (
        <div className={notice.type === 'success' ? 'rounded-xl border border-emerald-200 bg-emerald-50 p-3 text-emerald-700' : 'rounded-xl border border-rose-200 bg-rose-50 p-3 text-rose-700'}>
          {notice.message}
        </div>
      ) : null}

      <div className="grid grid-cols-1 gap-4 xl:grid-cols-3">
        <SectionCard title="Fail2ban" subtitle="Текущие показатели блокировок">
          <div className="space-y-2 text-sm">
            <p>Currently banned: <strong>{fail2banQuery.data?.currentlyBanned ?? 0}</strong></p>
            <p>Total banned: <strong>{fail2banQuery.data?.totalBanned ?? 0}</strong></p>
          </div>
        </SectionCard>

        <SectionCard title="Firewall" subtitle="Базовая статистика iptables">
          <div className="space-y-2 text-sm">
            <p>Dropped packets: <strong>{firewallStatsQuery.data?.droppedPackets ?? 0}</strong></p>
            <p>Active rules: <strong>{firewallStatsQuery.data?.activeRules ?? 0}</strong></p>
          </div>
        </SectionCard>

        <SectionCard title="Manual Unban" subtitle="Снять блокировку вручную по IP">
          <form
            className="space-y-3"
            onSubmit={(event) => {
              event.preventDefault();
              unbanMutation.mutate(manualIp.trim());
            }}
          >
            <input
              className="w-full rounded-lg border border-border px-3 py-2 text-sm"
              placeholder="Например 203.0.113.11"
              value={manualIp}
              onChange={(event) => setManualIp(event.target.value)}
              required
            />
            <ActionButton type="submit" variant="danger" disabled={unbanMutation.isPending}>Unban IP</ActionButton>
          </form>
        </SectionCard>
      </div>

      <div className="grid grid-cols-1 gap-4 xl:grid-cols-2">
        <SectionCard
          title="Banned IPs"
          subtitle={`Всего IP: ${bannedIpsQuery.data?.length ?? 0}`}
          action={<ActionButton variant="ghost" onClick={() => void queryClient.invalidateQueries({ queryKey: ['security', 'banned-ips'] })}>Обновить</ActionButton>}
        >
          <div className="overflow-x-auto">
            <table className="min-w-full text-sm">
              <thead>
                <tr className="text-left text-gray-500">
                  <th className="pb-2">IP</th>
                  <th className="pb-2">Reason</th>
                  <th className="pb-2">Time</th>
                  <th className="pb-2">Action</th>
                </tr>
              </thead>
              <tbody>
                {(bannedIpsQuery.data ?? []).map((ipItem: BannedIp) => (
                  <tr key={ipItem.ip} className="border-t border-border/60">
                    <td className="py-2 font-medium">{ipItem.ip}</td>
                    <td className="py-2">{ipItem.reason}</td>
                    <td className="py-2">{ipItem.time}</td>
                    <td className="py-2">
                      <ActionButton
                        variant="danger"
                        className="px-2 py-1 text-xs"
                        onClick={() => unbanMutation.mutate(ipItem.ip)}
                        disabled={unbanMutation.isPending}
                      >
                        Unban
                      </ActionButton>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
            {!bannedIpsQuery.isLoading && (bannedIpsQuery.data?.length ?? 0) === 0 ? <p className="pt-3 text-sm text-gray-500">Заблокированных IP нет.</p> : null}
          </div>
        </SectionCard>

        <SectionCard
          title="Firewall Rules"
          subtitle={`Загружено правил: ${firewallRulesQuery.data?.length ?? 0}`}
          action={<StatusBadge label="READ ONLY" variant="warning" />}
        >
          <div className="overflow-x-auto">
            <table className="min-w-full text-sm">
              <thead>
                <tr className="text-left text-gray-500">
                  <th className="pb-2">Chain</th>
                  <th className="pb-2">Rule</th>
                  <th className="pb-2">Packets</th>
                  <th className="pb-2">Bytes</th>
                </tr>
              </thead>
              <tbody>
                {(firewallRulesQuery.data ?? []).map((rule: FirewallRule, index) => (
                  <tr key={`${rule.chain}-${index}`} className="border-t border-border/60">
                    <td className="py-2">{rule.chain}</td>
                    <td className="py-2">{rule.rule}</td>
                    <td className="py-2">{rule.packets}</td>
                    <td className="py-2">{rule.bytes}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </SectionCard>
      </div>
    </section>
  );
}
