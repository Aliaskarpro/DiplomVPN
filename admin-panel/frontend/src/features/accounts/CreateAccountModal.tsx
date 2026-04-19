import { useState } from 'react';
import { X } from 'lucide-react';
import { ActionButton } from '@/components/ui/ActionButton';
import { ConfirmModal } from '@/components/ui/ConfirmModal';
import { useCreateAccount } from './hooks';

type Props = {
  onClose: () => void;
  onSuccess: () => void;
  onError: (error: Error) => void;
};

export function CreateAccountModal({ onClose, onSuccess, onError }: Props) {
  const [username, setUsername] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [isConfirmOpen, setIsConfirmOpen] = useState(false);
  const createMutation = useCreateAccount();

  const submitCreate = async () => {
    try {
      await createMutation.mutateAsync({
        username: username.trim(),
        email: email.trim(),
        password: password.trim() || undefined
      });
      onSuccess();
    } catch (error) {
      onError(error instanceof Error ? error : new Error('Unknown error'));
    } finally {
      setIsConfirmOpen(false);
    }
  };

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    setIsConfirmOpen(true);
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50">
      <div className="relative w-full max-w-md rounded-2xl bg-white p-6 shadow-xl">
        <button
          onClick={onClose}
          className="absolute right-4 top-4 text-gray-400 hover:text-gray-600"
        >
          <X className="h-5 w-5" />
        </button>

        <h3 className="mb-4 font-display text-xl font-bold">Создать новый аккаунт</h3>

        <form onSubmit={handleSubmit} className="space-y-4">
          <div>
            <label className="block text-sm font-medium text-gray-700">Имя пользователя</label>
            <input
              type="text"
              required
              value={username}
              onChange={(e) => setUsername(e.target.value)}
              placeholder="например, john_doe"
              className="mt-1 w-full rounded-lg border border-border px-3 py-2 text-sm focus:border-accent focus:outline-none"
            />
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700">Email</label>
            <input
              type="email"
              required
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              placeholder="user@example.com"
              className="mt-1 w-full rounded-lg border border-border px-3 py-2 text-sm focus:border-accent focus:outline-none"
            />
          </div>

          <div>
            <label className="block text-sm font-medium text-gray-700">Пароль (опционально)</label>
            <input
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              placeholder="Оставьте пусто для автогенерации"
              className="mt-1 w-full rounded-lg border border-border px-3 py-2 text-sm focus:border-accent focus:outline-none"
            />
            <p className="mt-1 text-xs text-gray-500">
              Если не указать пароль, он будет автоматически сгенерирован и отображен после создания.
            </p>
          </div>

          <div className="flex gap-2 pt-4">
            <ActionButton
              type="submit"
              disabled={createMutation.isPending || !username.trim() || !email.trim()}
              className="flex-1"
            >
              {createMutation.isPending ? 'Создание...' : 'Создать аккаунт'}
            </ActionButton>
            <ActionButton
              type="button"
              variant="ghost"
              onClick={onClose}
              className="flex-1"
            >
              Отменить
            </ActionButton>
          </div>
        </form>

        {createMutation.isError && (
          <div className="mt-4 rounded-lg border border-rose-200 bg-rose-50 p-3 text-sm text-rose-700">
            {createMutation.error instanceof Error
              ? createMutation.error.message
              : 'Ошибка при создании аккаунта'}
          </div>
        )}
      </div>

      {isConfirmOpen && (
        <ConfirmModal
          title="Подтвердите создание"
          description="Будут созданы аккаунт, VPN-клиент и пользователь RDP. Продолжить?"
          confirmText="Создать"
          onConfirm={() => void submitCreate()}
          onCancel={() => setIsConfirmOpen(false)}
          isPending={createMutation.isPending}
        />
      )}
    </div>
  );
}
