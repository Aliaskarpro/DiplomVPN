import uuid
import secrets
from datetime import datetime
from sqlalchemy.orm import Session
from sqlalchemy import or_, and_
import logging
from passlib.context import CryptContext

from models import (
    Account, VPNClient, VPNHistory, RDPHistory, PasswordHistory,
    AccountStatus, VPNStatus
)
from ssh_client import SSHClient

logger = logging.getLogger(__name__)
pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")

class AccountService:
    """Business logic layer for account operations."""
    
    def __init__(self, db: Session, ssh_client: SSHClient = None):
        self.db = db
        self.ssh_client = ssh_client
    
    def create_account(
        self,
        username: str,
        email: str,
        password: str = None
    ) -> Account:
        """Create new account with VPN client."""
        # Generate password if not provided
        if not password:
            password = secrets.token_urlsafe(12)
        
        account_id = str(uuid.uuid4())
        
        # Create account
        account = Account(
            id=account_id,
            username=username,
            email=email,
            password_hash=pwd_context.hash(password),
            status=AccountStatus.ACTIVE
        )
        self.db.add(account)
        self.db.flush()  # Flush to get account.id for VPN client creation
        
        # Calculate next available VPN IP
        existing_ips = self.db.query(VPNClient.ip_address).all()
        existing_nums = [int(ip[0].split('.')[-1]) for ip in existing_ips if ip[0].startswith('10.9.0.')]
        next_num = max(existing_nums) + 1 if existing_nums else 2
        vpn_ip = f"10.9.0.{next_num}"
        
        # Create VPN client via SSH
        try:
            if self.ssh_client:
                public_key, private_key = self.ssh_client.create_vpn_client(username, vpn_ip)
            else:
                # Mock for development
                public_key = secrets.token_urlsafe(32)
                private_key = secrets.token_urlsafe(32)
            
            vpn_client = VPNClient(
                id=str(uuid.uuid4()),
                account_id=account_id,
                public_key=public_key,
                private_key=private_key,
                ip_address=vpn_ip,
                name=username,
                status=VPNStatus.OFFLINE
            )
            account.active_vpn_client_id = vpn_client.id
            self.db.add(vpn_client)
            
            # Log history
            self._log_vpn_history(account_id, vpn_client.id, "account_created", "127.0.0.1")
            self._log_password_history(account_id, "system")
            
            self.db.commit()
            logger.info(f"Account created: {username}")
            return account
        except Exception as e:
            self.db.rollback()
            logger.error(f"Failed to create account: {e}")
            raise
    
    def delete_account(self, account_id: str):
        """Delete account and associated VPN client."""
        account = self.db.query(Account).filter(Account.id == account_id).first()
        if not account:
            raise ValueError(f"Account not found: {account_id}")
        
        try:
            # Delete VPN client via SSH
            if self.ssh_client and account.active_vpn_client_id:
                vpn_client = self.db.query(VPNClient).filter(
                    VPNClient.id == account.active_vpn_client_id
                ).first()
                if vpn_client:
                    self.ssh_client.delete_vpn_client(vpn_client.public_key)
            
            # Delete from database (cascade will handle related records)
            self.db.delete(account)
            self.db.commit()
            logger.info(f"Account deleted: {account_id}")
        except Exception as e:
            self.db.rollback()
            logger.error(f"Failed to delete account: {e}")
            raise
    
    def reset_password(self, account_id: str, new_password: str = None) -> str:
        """Reset account password."""
        account = self.db.query(Account).filter(Account.id == account_id).first()
        if not account:
            raise ValueError(f"Account not found: {account_id}")
        
        if not new_password:
            new_password = secrets.token_urlsafe(12)
        
        account.password_hash = pwd_context.hash(new_password)
        self._log_password_history(account_id, "admin")
        self.db.commit()
        logger.info(f"Password reset: {account_id}")
        return new_password
    
    def get_accounts(
        self,
        search: str = None,
        status: str = None,
        vpn_status: str = None
    ) -> list[Account]:
        """Get filtered list of accounts."""
        query = self.db.query(Account)
        
        if search:
            search_term = f"%{search}%"
            query = query.filter(
                or_(
                    Account.username.ilike(search_term),
                    Account.email.ilike(search_term)
                )
            )
        
        if status and status != "all":
            query = query.filter(Account.status == status)
        
        if vpn_status and vpn_status != "all":
            if vpn_status == "online":
                query = query.join(Account.vpn_clients).filter(VPNClient.status == VPNStatus.ONLINE)
            else:
                query = query.join(Account.vpn_clients).filter(VPNClient.status == VPNStatus.OFFLINE)
        
        return query.all()
    
    def get_account_detail(self, account_id: str) -> Account:
        """Get single account with relations."""
        account = self.db.query(Account).filter(Account.id == account_id).first()
        if not account:
            raise ValueError(f"Account not found: {account_id}")
        return account
    
    def get_account_history(self, account_id: str) -> dict:
        """Get aggregated history for account."""
        vpn_history = self.db.query(VPNHistory).filter(
            VPNHistory.account_id == account_id
        ).order_by(VPNHistory.timestamp.desc()).limit(100).all()
        
        rdp_history = self.db.query(RDPHistory).filter(
            RDPHistory.account_id == account_id
        ).order_by(RDPHistory.connected_at.desc()).limit(100).all()
        
        password_history = self.db.query(PasswordHistory).filter(
            PasswordHistory.account_id == account_id
        ).order_by(PasswordHistory.changed_at.desc()).limit(50).all()
        
        return {
            "vpn": [self._vpn_history_to_dict(h) for h in vpn_history],
            "rdp": [self._rdp_history_to_dict(h) for h in rdp_history],
            "password": [self._password_history_to_dict(h) for h in password_history]
        }
    
    def download_vpn_config(self, account_id: str) -> str:
        """Generate WireGuard client config."""
        account = self.get_account_detail(account_id)
        vpn_client = self.db.query(VPNClient).filter(
            VPNClient.id == account.active_vpn_client_id
        ).first()
        
        if not vpn_client:
            raise ValueError("VPN client not configured")
        
        # Generate config
        config = f"""[Interface]
PrivateKey = {vpn_client.private_key}
Address = {vpn_client.ip_address}/32
DNS = 8.8.8.8, 8.8.4.4

[Peer]
PublicKey = <SERVER_PUBLIC_KEY>
AllowedIPs = 10.9.0.0/24
Endpoint = 94.131.92.101:51820
PersistentKeepalive = 25
"""
        return config
    
    # Helper methods
    def _log_vpn_history(self, account_id: str, vpn_client_id: str, action: str, ip_address: str):
        """Log VPN event."""
        history = VPNHistory(
            id=str(uuid.uuid4()),
            account_id=account_id,
            vpn_client_id=vpn_client_id,
            action=action,
            ip_address=ip_address,
            timestamp=datetime.utcnow()
        )
        self.db.add(history)
    
    def _log_password_history(self, account_id: str, changed_by: str):
        """Log password change."""
        history = PasswordHistory(
            id=str(uuid.uuid4()),
            account_id=account_id,
            changed_by=changed_by,
            changed_at=datetime.utcnow()
        )
        self.db.add(history)
    
    @staticmethod
    def _vpn_history_to_dict(history: VPNHistory) -> dict:
        return {
            "id": history.id,
            "timestamp": history.timestamp.isoformat(),
            "action": history.action,
            "ipAddress": history.ip_address
        }
    
    @staticmethod
    def _rdp_history_to_dict(history: RDPHistory) -> dict:
        duration = None
        if history.disconnected_at:
            duration = int((history.disconnected_at - history.connected_at).total_seconds())
        
        return {
            "id": history.id,
            "user": history.user,
            "ipAddress": history.ip_address,
            "connectedAt": history.connected_at.isoformat(),
            "disconnectedAt": history.disconnected_at.isoformat() if history.disconnected_at else None,
            "duration": duration
        }
    
    @staticmethod
    def _password_history_to_dict(history: PasswordHistory) -> dict:
        return {
            "id": history.id,
            "changedAt": history.changed_at.isoformat(),
            "changedBy": history.changed_by
        }
