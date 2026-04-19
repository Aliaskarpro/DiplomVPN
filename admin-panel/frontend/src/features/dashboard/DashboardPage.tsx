import { Activity, Ban, Network, Users } from 'lucide-react';
import { useDashboardStats } from '@/features/dashboard/useDashboardStats';

type StatCardProps = {
  title: string;
  value: string;
  tone?: 'default' | 'warning';
  icon: React.ComponentType<{ className?: string }>;
};

function StatCard({ title, value, tone = 'default', icon: Icon }: StatCardProps) {
  return (
    <article className="rounded-2xl border border-border bg-white p-5 shadow-sm">
      <div className="flex items-start justify-between">
        <div>
          <p className="text-sm text-gray-500">{title}</p>
          <p className="mt-2 text-3xl font-bold tracking-tight">{value}</p>
        </div>
        <div className={tone === 'warning' ? 'rounded-xl bg-warning/20 p-2 text-orange-700' : 'rounded-xl bg-accentSoft/30 p-2 text-accent'}>
          <Icon className="h-5 w-5" />
        </div>
      </div>
    </article>
  );
}

function formatUpdatedAt(iso?: string): string {
  if (!iso) {
    return 'n/a';
  }
  const date = new Date(iso);
  return date.toLocaleString('ru-RU');
}

export function DashboardPage() {
  const { data, isLoading, isFetching, isError, error } = useDashboardStats();

  return (
    <section>
      <div className="flex flex-wrap items-end justify-between gap-3">
        <div>
          <h2 className="font-display text-3xl font-bold">Dashboard</h2>
          <p className="mt-2 text-gray-600">Живые метрики из текущего Flask API с автообновлением каждые 15 секунд.</p>
        </div>
        <p className="text-sm text-gray-500">
          Обновлено: {formatUpdatedAt(data?.timestamp)} {isFetching ? '• синхронизация...' : ''}
        </p>
      </div>

      {isError ? (
        <div className="mt-6 rounded-2xl border border-red-200 bg-red-50 p-4 text-red-700">
          Не удалось загрузить данные dashboard: {error instanceof Error ? error.message : 'unknown error'}
        </div>
      ) : null}

      <div className="mt-6 grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <StatCard title="VPN подключения" value={isLoading ? '...' : String(data?.vpnConnections ?? 0)} icon={Network} />
        <StatCard title="RDP сессии" value={isLoading ? '...' : String(data?.rdpSessions ?? 0)} icon={Activity} />
        <StatCard title="Заблокированные атаки" value={isLoading ? '...' : String(data?.blockedAttacks ?? 0)} icon={Ban} tone="warning" />
        <StatCard title="Пользователи" value={isLoading ? '...' : String(data?.totalUsers ?? 0)} icon={Users} />
      </div>

      <div className="mt-4 grid grid-cols-1 gap-4 md:grid-cols-3">
        <article className="rounded-2xl border border-border bg-white p-4 shadow-sm">
          <p className="text-sm text-gray-500">CPU usage</p>
          <p className="mt-2 text-2xl font-bold">{data?.cpuUsage ?? 0}%</p>
        </article>
        <article className="rounded-2xl border border-border bg-white p-4 shadow-sm">
          <p className="text-sm text-gray-500">Memory usage</p>
          <p className="mt-2 text-2xl font-bold">{data?.memoryUsage ?? 0}%</p>
        </article>
        <article className="rounded-2xl border border-border bg-white p-4 shadow-sm">
          <p className="text-sm text-gray-500">System load</p>
          <p className="mt-2 text-2xl font-bold">{data?.systemLoad ?? 0}</p>
        </article>
      </div>
    </section>
  );
}
