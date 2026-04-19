import { apiGet } from '@/lib/api';

export type DashboardStats = {
  vpnConnections: number;
  rdpSessions: number;
  blockedAttacks: number;
  totalUsers: number;
  timestamp: string;
  systemLoad?: number;
  memoryUsage?: number;
  cpuUsage?: number;
};

export function getDashboardStats() {
  return apiGet<DashboardStats>('/dashboard');
}
