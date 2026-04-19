import { X } from 'lucide-react';
import { ActionButton } from '@/components/ui/ActionButton';

type Props = {
  title: string;
  description: string;
  confirmText?: string;
  cancelText?: string;
  danger?: boolean;
  isPending?: boolean;
  onConfirm: () => void;
  onCancel: () => void;
};

export function ConfirmModal({
  title,
  description,
  confirmText = 'Подтвердить',
  cancelText = 'Отмена',
  danger = false,
  isPending = false,
  onConfirm,
  onCancel
}: Props) {
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
      <div className="relative w-full max-w-md rounded-2xl bg-white p-6 shadow-xl">
        <button
          onClick={onCancel}
          className="absolute right-4 top-4 text-gray-400 hover:text-gray-600"
          aria-label="Закрыть"
        >
          <X className="h-5 w-5" />
        </button>

        <h3 className="font-display text-xl font-bold text-gray-900">{title}</h3>
        <p className="mt-2 text-sm text-gray-600">{description}</p>

        <div className="mt-6 flex gap-2">
          <ActionButton
            type="button"
            variant={danger ? 'danger' : 'primary'}
            onClick={onConfirm}
            disabled={isPending}
            className="flex-1"
          >
            {isPending ? 'Выполняется...' : confirmText}
          </ActionButton>
          <ActionButton type="button" variant="ghost" onClick={onCancel} className="flex-1" disabled={isPending}>
            {cancelText}
          </ActionButton>
        </div>
      </div>
    </div>
  );
}
