import { useQuery } from '@tanstack/react-query';
import { ActionButton } from '@/components/ui/ActionButton';
import { SectionCard } from '@/components/ui/SectionCard';
import { StatusBadge } from '@/components/ui/StatusBadge';
import { getHealthInfo } from '@/features/settings/api';
import { appConfig } from '@/lib/config';

export function SettingsPage() {
  const healthQuery = useQuery({ queryKey: ['settings', 'health'], queryFn: getHealthInfo, refetchInterval: 30_000 });

  return (
    <section className="space-y-6">
      <header>
        <h2 className="font-display text-3xl font-bold">Settings</h2>
        <p className="mt-2 text-gray-600">Системная информация фронтенда и проверка доступности backend API.</p>
      </header>

      <div className="grid grid-cols-1 gap-4 xl:grid-cols-2">
        <SectionCard
          title="Backend Health"
          subtitle="Проверка endpoint /api/health"
          action={
            <StatusBadge
              label={healthQuery.data?.status?.toUpperCase() ?? 'UNKNOWN'}
              variant={healthQuery.data?.status === 'healthy' ? 'online' : 'warning'}
            />
          }
        >
          <div className="space-y-2 text-sm text-gray-700">
            <p>API status: <strong>{healthQuery.data?.status ?? 'n/a'}</strong></p>
            <p>API timestamp: <strong>{healthQuery.data?.timestamp ?? 'n/a'}</strong></p>
          </div>
          <div className="mt-4">
            <ActionButton variant="ghost" onClick={() => void healthQuery.refetch()}>Проверить снова</ActionButton>
          </div>
        </SectionCard>

        <SectionCard title="Runtime Config" subtitle="Значения берутся из Vite env">
          <div className="space-y-2 text-sm text-gray-700">
            <p>VITE_API_URL: <strong>{appConfig.apiUrl}</strong></p>
            <p>VITE_WS_URL: <strong>{appConfig.wsUrl}</strong></p>
            <p>Mode: <strong>{import.meta.env.MODE}</strong></p>
            <p>Build tool: <strong>Vite + React + TypeScript</strong></p>
          </div>
        </SectionCard>
      </div>
    </section>
  );
}
