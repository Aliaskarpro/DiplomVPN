import { apiDelete, apiGet, apiPost } from '@/lib/api';

export type ServiceStatus = {
  status: 'online' | 'offline' | string;
  service: string;
};

export type VPNClient = {
  name: string;
  publicKey: string;
  publicKeyFull?: string;
  ip: string;
  endpoint: string;
  lastHandshake: string;
  rxTx: string;
  status: 'online' | 'offline' | string;
};

export type ActionResult = {
  success: boolean;
  message: string;
  output?: string;
};

export type AddVpnClientPayload = {
  name: string;
  ip: string;
};

export type AddVpnClientResult = {
  success: boolean;
  message: string;
  publicKey: string;
  privateKey: string;
};

export function getVpnStatus() {
  return apiGet<ServiceStatus>('/vpn/status');
}

export function getVpnClients() {
  return apiGet<VPNClient[]>('/vpn/clients');
}

export function controlVpn(action: 'start' | 'stop' | 'restart') {
  return apiPost<ActionResult>(`/vpn/control/${action}`);
}

export function addVpnClient(payload: AddVpnClientPayload) {
  return apiPost<AddVpnClientResult, AddVpnClientPayload>('/vpn/clients', payload);
}

export function deleteVpnClient(publicKey: string) {
  return apiDelete<ActionResult>(`/vpn/clients/${encodeURIComponent(publicKey)}`);
}
