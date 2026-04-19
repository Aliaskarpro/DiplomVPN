import { Navigate, Outlet, useLocation } from 'react-router-dom';
import { isAuthenticated } from '@/features/auth/auth';

export function ProtectedRoute() {
  const location = useLocation();

  if (!isAuthenticated()) {
    return <Navigate to="/login" replace state={{ from: location }} />;
  }

  return <Outlet />;
}
