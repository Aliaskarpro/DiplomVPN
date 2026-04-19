from datetime import datetime
from sqlalchemy import Column, String, DateTime, ForeignKey, Integer, Enum as SQLEnum
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.orm import relationship
import enum

Base = declarative_base()

class AccountStatus(str, enum.Enum):
    ACTIVE = "active"
    INACTIVE = "inactive"

class VPNStatus(str, enum.Enum):
    ONLINE = "online"
    OFFLINE = "offline"

class Account(Base):
    __tablename__ = "accounts"
    
    id = Column(String(36), primary_key=True)
    username = Column(String(255), unique=True, nullable=False, index=True)
    email = Column(String(255), unique=True, nullable=False, index=True)
    password_hash = Column(String(255), nullable=False)
    status = Column(SQLEnum(AccountStatus), default=AccountStatus.ACTIVE, nullable=False)
    active_vpn_client_id = Column(String(36), ForeignKey("vpn_clients.id", ondelete="SET NULL"), nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    
    # Relationships
    vpn_clients = relationship(
        "VPNClient",
        back_populates="account",
        cascade="all, delete-orphan",
        foreign_keys="VPNClient.account_id"
    )
    active_vpn_client = relationship(
        "VPNClient",
        foreign_keys=[active_vpn_client_id],
        uselist=False,
        post_update=True
    )
    vpn_history = relationship("VPNHistory", back_populates="account", cascade="all, delete-orphan")
    rdp_history = relationship("RDPHistory", back_populates="account", cascade="all, delete-orphan")
    password_history = relationship("PasswordHistory", back_populates="account", cascade="all, delete-orphan")

class VPNClient(Base):
    __tablename__ = "vpn_clients"
    
    id = Column(String(36), primary_key=True)
    account_id = Column(String(36), ForeignKey("accounts.id", ondelete="CASCADE"), nullable=False, index=True)
    public_key = Column(String(255), nullable=False, unique=True)
    private_key = Column(String(255), nullable=False)
    ip_address = Column(String(45), nullable=False, unique=True)  # IPv4 or IPv6
    name = Column(String(255), nullable=False)
    status = Column(SQLEnum(VPNStatus), default=VPNStatus.OFFLINE, nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow, nullable=False)
    
    # Relationships
    account = relationship("Account", back_populates="vpn_clients", foreign_keys=[account_id])
    history = relationship("VPNHistory", back_populates="vpn_client", cascade="all, delete-orphan")

class VPNHistory(Base):
    __tablename__ = "vpn_history"
    
    id = Column(String(36), primary_key=True)
    account_id = Column(String(36), ForeignKey("accounts.id", ondelete="CASCADE"), nullable=False, index=True)
    vpn_client_id = Column(String(36), ForeignKey("vpn_clients.id", ondelete="CASCADE"), nullable=True)
    action = Column(String(255), nullable=False)  # "connected", "disconnected", "key_rotated", etc
    ip_address = Column(String(45), nullable=False)  # Source IP
    timestamp = Column(DateTime, default=datetime.utcnow, nullable=False, index=True)
    
    # Relationships
    account = relationship("Account", back_populates="vpn_history")
    vpn_client = relationship("VPNClient", back_populates="history")

class RDPHistory(Base):
    __tablename__ = "rdp_history"
    
    id = Column(String(36), primary_key=True)
    account_id = Column(String(36), ForeignKey("accounts.id", ondelete="CASCADE"), nullable=False, index=True)
    user = Column(String(255), nullable=False)
    ip_address = Column(String(45), nullable=False)
    connected_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    disconnected_at = Column(DateTime, nullable=True)
    duration = Column(Integer, nullable=True)  # in seconds
    
    # Relationships
    account = relationship("Account", back_populates="rdp_history")

class PasswordHistory(Base):
    __tablename__ = "password_history"
    
    id = Column(String(36), primary_key=True)
    account_id = Column(String(36), ForeignKey("accounts.id", ondelete="CASCADE"), nullable=False, index=True)
    changed_at = Column(DateTime, default=datetime.utcnow, nullable=False)
    changed_by = Column(String(255), nullable=False)  # "admin", "user", "system"
    
    # Relationships
    account = relationship("Account", back_populates="password_history")
