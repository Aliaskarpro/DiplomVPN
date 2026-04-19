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
        <h2 className="font-display text-3xl font-bold">Параметры</h2>
        <p className="mt-2 text-gray-600">Настройки системы и информация о статусе.</p>
      </header>

      <div className="grid grid-cols-1 gap-4 xl:grid-cols-2">
        <SectionCard
          title="Статус Backend"
          subtitle="Проверка доступности API"
          action={
            <StatusBadge
              label={healthQuery.data?.status?.toUpperCase() ?? 'UNKNOWN'}
              variant={healthQuery.data?.status === 'healthy' ? 'online' : 'warning'}
            />
          }
        >
          <div className="space-y-2 text-sm text-gray-700">
            <p>Статус API: <strong>{healthQuery.data?.status ?? 'n/a'}</strong></p>
            <p>Временная метка API: <strong>{healthQuery.data?.timestamp ?? 'n/a'}</strong></p>
          </div>
          <div className="mt-4">
            <ActionButton variant="ghost" onClick={() => void healthQuery.refetch()}>Проверить еще раз</ActionButton>
          </div>
        </SectionCard>

        <SectionCard title="Конфигурация приложения" subtitle="Параметры среды выполнения">
          <div className="space-y-2 text-sm text-gray-700">
            <p>VITE_API_URL: <strong>{appConfig.apiUrl}</strong></p>
            <p>VITE_WS_URL: <strong>{appConfig.wsUrl}</strong></p>
            <p>Режим: <strong>{import.meta.env.MODE}</strong></p>
            <p>Инструмент сборки: <strong>Vite + React + TypeScript</strong></p>
          </div>
        </SectionCard>
      </div>

      <SectionCard
        title="Мониторинг и Grafana"
        subtitle="Прямые ссылки на системы мониторинга"
      >
        <div className="space-y-3">
          <div>
            <p className="mb-2 text-sm font-medium text-gray-700">Grafana Dashboard</p>
            <a
              href="http://94.131.92.101:3000/"
              target="_blank"
              rel="noopener noreferrer"
              className="text-accent hover:underline text-sm"
            >
              http://94.131.92.101:3000/
            </a>
          </div>
          <div>
            <p className="mb-2 text-sm font-medium text-gray-700">Инструкции</p>
            <ul className="space-y-1 text-sm text-gray-600">
              <li>• Используйте админ аккаунт для входа в Grafana</li>
              <li>• Графики обновляются в реальном времени каждые 10 секунд</li>
              <li>• Доступ ограничен только из локальной сети</li>
            </ul>
          </div>
        </div>
      </SectionCard>

      <SectionCard
        title="Контакты администратора"
        subtitle="Связь с командой поддержки"
      >
        <div className="space-y-2 text-sm text-gray-700">
          <p>Администратор сервера: <strong>ali</strong></p>
          <p>IP адрес сервера: <strong>94.131.92.101</strong></p>
          <p>SSH порт: <strong>22</strong></p>
          <p>VPN порт: <strong>51820 (UDP)</strong></p>
        </div>
      </SectionCard>
    </section>
  );
}
