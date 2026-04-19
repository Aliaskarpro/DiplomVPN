import { apiGet } from '@/lib/api';

export type HealthInfo = {
  status: string;
  timestamp: string;
};

export function getHealthInfo() {
  return apiGet<HealthInfo>('/health');
}
