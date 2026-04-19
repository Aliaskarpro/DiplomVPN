import paramiko
import os
from typing import Tuple
import logging
import shlex

logger = logging.getLogger(__name__)

class SSHClient:
    """SSH wrapper for remote WireGuard operations."""
    
    def __init__(self, host: str, username: str, key_path: str):
        self.host = host
        self.username = username
        self.key_path = key_path
        self.client = None
    
    def connect(self):
        """Establish SSH connection."""
        try:
            self.client = paramiko.SSHClient()
            self.client.set_missing_host_key_policy(paramiko.AutoAddPolicy())
            self.client.connect(
                self.host,
                username=self.username,
                key_filename=self.key_path,
                timeout=10
            )
            logger.info(f"SSH connected to {self.host}")
        except Exception as e:
            logger.error(f"SSH connection failed: {e}")
            raise
    
    def disconnect(self):
        """Close SSH connection."""
        if self.client:
            self.client.close()
            logger.info(f"SSH disconnected from {self.host}")
    
    def execute(self, command: str) -> Tuple[str, str]:
        """Execute remote command."""
        if not self.client:
            raise RuntimeError("Not connected to SSH server")
        
        try:
            stdin, stdout, stderr = self.client.exec_command(command, timeout=30)
            exit_status = stdout.channel.recv_exit_status()
            out = stdout.read().decode('utf-8').strip()
            err = stderr.read().decode('utf-8').strip()
            if exit_status != 0:
                raise RuntimeError(f"Remote command failed ({exit_status}): {command}; stderr={err}; stdout={out}")
            return out, err
        except Exception as e:
            logger.error(f"Command execution failed: {e}")
            raise
    
    def create_vpn_client(self, name: str, ip_address: str) -> Tuple[str, str]:
        """
        Create VPN client and return (public_key, private_key).
        Assumes wg and systemctl are available on the server.
        """
        try:
            # Generate key pair locally first
            priv_key_out, _ = self.execute("wg genkey")
            private_key = priv_key_out
            
            # Derive public key
            pub_key_out, _ = self.execute(f"echo '{private_key}' | wg pubkey")
            public_key = pub_key_out
            
            # Add peer to WireGuard
            add_peer_cmd = f"sudo wg set wg0 peer {public_key} allowed-ips {ip_address}/32"
            self.execute(add_peer_cmd)
            
            # Save persistent config
            save_cmd = f"sudo wg-quick save wg0"
            self.execute(save_cmd)
            
            logger.info(f"VPN client created: {name} -> {ip_address}")
            return public_key, private_key
        except Exception as e:
            logger.error(f"Failed to create VPN client: {e}")
            raise
    
    def delete_vpn_client(self, public_key: str):
        """Remove VPN client by public key."""
        try:
            delete_cmd = f"sudo wg set wg0 peer {public_key} remove"
            self.execute(delete_cmd)
            
            # Save persistent config
            save_cmd = f"sudo wg-quick save wg0"
            self.execute(save_cmd)
            
            logger.info(f"VPN client deleted: {public_key[:20]}...")
        except Exception as e:
            logger.error(f"Failed to delete VPN client: {e}")
            raise

    def create_rdp_user(self, username: str, password: str):
        """Create or update RDP/Linux user on remote host."""
        try:
            safe_username = shlex.quote(username)

            exists_out, _ = self.execute(f"id -u {safe_username} >/dev/null 2>&1 && echo exists || echo missing")
            if exists_out.strip() != "exists":
                self.execute(f"sudo useradd -m -s /bin/bash {safe_username}")

            passwd_payload = f"{username}:{password}".replace("'", "'\"'\"'")
            self.execute(f"echo '{passwd_payload}' | sudo chpasswd")
            logger.info(f"RDP user created/updated: {username}")
        except Exception as e:
            logger.error(f"Failed to create RDP user: {e}")
            raise

    def delete_rdp_user(self, username: str):
        """Delete RDP/Linux user on remote host (if exists)."""
        try:
            safe_username = shlex.quote(username)
            exists_out, _ = self.execute(f"id -u {safe_username} >/dev/null 2>&1 && echo exists || echo missing")
            if exists_out.strip() != "exists":
                return

            # Stop user processes before deleting account.
            self.execute(f"sudo pkill -KILL -u {safe_username} >/dev/null 2>&1 || true")
            self.execute(f"sudo userdel -r {safe_username} >/dev/null 2>&1 || sudo userdel {safe_username}")
            logger.info(f"RDP user deleted: {username}")
        except Exception as e:
            logger.error(f"Failed to delete RDP user: {e}")
            raise
    
    def reload_wireguard(self):
        """Restart WireGuard service."""
        try:
            self.execute("sudo systemctl restart wg-quick@wg0")
            logger.info("WireGuard restarted")
        except Exception as e:
            logger.error(f"Failed to restart WireGuard: {e}")
            raise
    
    def get_wg_status(self) -> dict:
        """Get WireGuard interface status."""
        try:
            status_out, _ = self.execute("sudo wg show wg0")
            # Parse output - this is simplified
            return {
                "status": "online" if "interface" in status_out else "offline",
                "output": status_out
            }
        except Exception as e:
            logger.error(f"Failed to get WireGuard status: {e}")
            return {"status": "offline", "output": ""}
