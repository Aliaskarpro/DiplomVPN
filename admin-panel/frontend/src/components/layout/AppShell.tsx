import { Shield, Network, Monitor, Users, Settings, Lock } from 'lucide-react';
import { NavLink, Outlet } from 'react-router-dom';
import { cn } from '@/lib/cn';

const navItems = [
  { to: '/dashboard', label: 'Дашборд', icon: Shield },
  { to: '/vpn', label: 'VPN', icon: Network },
  { to: '/rdp', label: 'RDP', icon: Monitor },
  { to: '/security', label: 'Безопасность', icon: Lock },
  { to: '/accounts', label: 'Аккаунты', icon: Users },
  { to: '/settings', label: 'Параметры', icon: Settings }
];

export function AppShell() {
  return (
    <div className="min-h-screen bg-background text-foreground">
      <div className="pointer-events-none fixed inset-0 -z-10 bg-[radial-gradient(circle_at_10%_10%,rgba(0,109,119,0.15),transparent_45%),radial-gradient(circle_at_90%_0%,rgba(226,149,120,0.18),transparent_30%)]" />
      <div className="mx-auto grid min-h-screen max-w-[1400px] grid-cols-1 gap-4 p-4 md:grid-cols-[260px_1fr] md:p-8">
        <aside className="rounded-3xl border border-border/80 bg-card/90 p-5 shadow-panel backdrop-blur">
          <h1 className="font-display text-2xl font-bold tracking-tight text-accent">Admin Console</h1>
          <p className="mt-1 text-sm text-gray-500">VPN & RDP Management</p>
          <nav className="mt-8 space-y-2">
            {navItems.map((item) => {
              const Icon = item.icon;
              return (
                <NavLink
                  key={item.to}
                  to={item.to}
                  className={({ isActive }) =>
                    cn(
                      'flex items-center gap-3 rounded-xl px-3 py-2 text-sm font-medium transition',
                      isActive ? 'bg-accent text-white' : 'text-gray-600 hover:bg-accentSoft/30 hover:text-foreground'
                    )
                  }
                >
                  <Icon className="h-4 w-4" />
                  {item.label}
                </NavLink>
              );
            })}
          </nav>
        </aside>

        <main className="rounded-3xl border border-border/80 bg-card/90 p-6 shadow-panel backdrop-blur md:p-8">
          <Outlet />
        </main>
      </div>
    </div>
  );
}
