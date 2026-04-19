import { useMemo, useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { ActionButton } from '@/components/ui/ActionButton';
import { SectionCard } from '@/components/ui/SectionCard';
import { StatusBadge } from '@/components/ui/StatusBadge';
import { getRdpUsers, type RDPUser } from '@/features/rdp/api';

export function UsersPage() {
  const [search, setSearch] = useState('');
  const usersQuery = useQuery({ queryKey: ['users', 'list'], queryFn: getRdpUsers, refetchInterval: 30_000 });

  const filteredUsers = useMemo(() => {
    const source = usersQuery.data ?? [];
    const query = search.trim().toLowerCase();
    if (!query) {
      return source;
    }
    return source.filter((user) => user.username.toLowerCase().includes(query) || user.group.toLowerCase().includes(query));
  }, [usersQuery.data, search]);

  return (
    <section className="space-y-6">
      <header>
        <h2 className="font-display text-3xl font-bold">Users</h2>
        <p className="mt-2 text-gray-600">Список системных пользователей (источник: /api/rdp/users).</p>
      </header>

      <SectionCard
        title="Пользователи"
        subtitle={`Найдено: ${filteredUsers.length}`}
        action={<ActionButton variant="ghost" onClick={() => void usersQuery.refetch()}>Обновить</ActionButton>}
      >
        <div className="mb-3">
          <input
            className="w-full rounded-lg border border-border px-3 py-2 text-sm md:max-w-sm"
            placeholder="Поиск по username/group"
            value={search}
            onChange={(event) => setSearch(event.target.value)}
          />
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
                  <td className="py-2 font-medium">{user.username}</td>
                  <td className="py-2">{user.group}</td>
                  <td className="py-2">{user.lastLogin}</td>
                  <td className="py-2"><StatusBadge label={user.status} variant="active" /></td>
                </tr>
              ))}
            </tbody>
          </table>
          {!usersQuery.isLoading && filteredUsers.length === 0 ? <p className="pt-3 text-sm text-gray-500">Пользователи не найдены.</p> : null}
        </div>
      </SectionCard>
    </section>
  );
}
