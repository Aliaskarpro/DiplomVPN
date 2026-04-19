import { cn } from '@/lib/cn';

type StatusVariant = 'online' | 'offline' | 'active' | 'warning' | 'neutral';

const variantClassMap: Record<StatusVariant, string> = {
  online: 'bg-emerald-100 text-emerald-700',
  offline: 'bg-rose-100 text-rose-700',
  active: 'bg-sky-100 text-sky-700',
  warning: 'bg-amber-100 text-amber-700',
  neutral: 'bg-slate-100 text-slate-700'
};

type StatusBadgeProps = {
  label: string;
  variant?: StatusVariant;
};

export function StatusBadge({ label, variant = 'neutral' }: StatusBadgeProps) {
  return (
    <span className={cn('inline-flex items-center rounded-full px-2 py-1 text-xs font-semibold', variantClassMap[variant])}>
      {label}
    </span>
  );
}
