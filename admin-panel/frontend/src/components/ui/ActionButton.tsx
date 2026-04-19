import { cn } from '@/lib/cn';
import { type ButtonHTMLAttributes } from 'react';

type Variant = 'primary' | 'danger' | 'ghost';

type ActionButtonProps = ButtonHTMLAttributes<HTMLButtonElement> & {
  variant?: Variant;
};

const variantMap: Record<Variant, string> = {
  primary: 'bg-accent text-white hover:bg-accent/90',
  danger: 'bg-rose-600 text-white hover:bg-rose-700',
  ghost: 'bg-slate-100 text-slate-700 hover:bg-slate-200'
};

export function ActionButton({ className, variant = 'primary', ...props }: ActionButtonProps) {
  return (
    <button
      className={cn(
        'rounded-lg px-3 py-2 text-sm font-semibold transition disabled:cursor-not-allowed disabled:opacity-50',
        variantMap[variant],
        className
      )}
      {...props}
    />
  );
}
