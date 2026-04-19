import { apiGet, apiPost } from '@/lib/api';

export type Fail2banStats = {
  currentlyBanned: number;
  totalBanned: number;
};

export type FirewallStats = {
  droppedPackets: number;
  activeRules: number;
};

export type BannedIp = {
  ip: string;
  reason: string;
  time: string;
};

export type FirewallRule = {
  chain: string;
  rule: string;
  packets: string;
  bytes: string;
};

export type ActionResult = {
  success: boolean;
  message: string;
};

export function getFail2banStats() {
  return apiGet<Fail2banStats>('/security/fail2ban');
}

export function getFirewallStats() {
  return apiGet<FirewallStats>('/security/firewall');
}

export function getBannedIps() {
  return apiGet<BannedIp[]>('/security/banned-ips');
}

export function getFirewallRules() {
  return apiGet<FirewallRule[]>('/security/firewall-rules');
}

export function unbanIp(ip: string) {
  return apiPost<ActionResult>(`/security/unban/${encodeURIComponent(ip)}`);
}
