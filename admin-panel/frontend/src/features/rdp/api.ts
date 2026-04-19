import { apiGet, apiPost } from '@/lib/api';

export type ServiceStatus = {
  status: 'online' | 'offline' | string;
  service: string;
};

export type RDPSession = {
  user: string;
  terminal: string;
  ip: string;
  connected: string;
  duration: string;
  status: string;
};

export type RDPUser = {
  username: string;
  group: string;
  lastLogin: string;
  status: string;
};

export type ActionResult = {
  success: boolean;
  message: string;
  output?: string;
};

export function getRdpStatus() {
  return apiGet<ServiceStatus>('/rdp/status');
}

export function getRdpSessions() {
  return apiGet<RDPSession[]>('/rdp/sessions');
}

export function getRdpUsers() {
  return apiGet<RDPUser[]>('/rdp/users');
}

export function controlRdp(action: 'start' | 'stop' | 'restart') {
  return apiPost<ActionResult>(`/rdp/control/${action}`);
}
