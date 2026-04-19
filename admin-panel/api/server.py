#!/usr/bin/env python3
"""
VPN & RDP Admin Panel API Server
Provides REST API for managing VPN and RDP services
"""

from flask import Flask, jsonify, request, Response
from flask_cors import CORS
import subprocess
import json
import os
import time
from datetime import datetime
from functools import wraps
import uuid
import re
from urllib.parse import urlencode
from urllib.request import Request, urlopen
from urllib.error import URLError, HTTPError

# Database and service imports
from database import get_db, init_db, SessionLocal
from models import Account, VPNClient, VPNHistory
from services.account_service import AccountService
from ssh_client import SSHClient

app = Flask(__name__)
CORS(app)  # Enable CORS for frontend

# Configuration
WIREGUARD_CONFIG = '/etc/wireguard/wg0.conf'
WIREGUARD_CLIENTS_DIR = '/etc/wireguard/clients'
SSH_HOST = os.environ.get('SSH_HOST', '94.131.92.101')
SSH_USER = os.environ.get('SSH_USER', 'ali')
SSH_KEY = os.environ.get('SSH_KEY', '/root/keys/ssh-key-1775144646793')
GRAFANA_URL = os.environ.get('GRAFANA_URL', 'http://127.0.0.1:3000').rstrip('/')
GRAFANA_API_KEY = os.environ.get('GRAFANA_API_KEY', '')

# Initialize database
init_db()

# Helper functions
def run_command(command):
    """Execute shell command and return output"""
    try:
        result = subprocess.run(
            command,
            shell=True,
            capture_output=True,
            text=True,
            timeout=30
        )
        return {
            'success': result.returncode == 0,
            'output': result.stdout,
            'error': result.stderr
        }
    except subprocess.TimeoutExpired:
        return {
            'success': False,
            'output': '',
            'error': 'Command timeout'
        }
    except Exception as e:
        return {
            'success': False,
            'output': '',
            'error': str(e)
        }

# Dashboard endpoints
@app.route('/api/dashboard', methods=['GET'])
def get_dashboard_data():
    """Get dashboard statistics"""
    try:
        # VPN connections
        vpn_result = run_command('sudo wg show wg0 | grep peer | wc -l')
        vpn_connections = int(vpn_result['output'].strip()) if vpn_result['success'] else 0

        # RDP sessions
        rdp_result = run_command('who | grep -c "(:0)"')
        rdp_sessions = int(rdp_result['output'].strip()) if rdp_result['success'] else 0

        # Blocked attacks (from iptables)
        blocked_result = run_command('sudo iptables -L INPUT -v -n | grep DROP | awk \'{sum+=$1} END {print sum}\'')
        blocked_attacks = int(blocked_result['output'].strip()) if blocked_result['success'] and blocked_result['output'].strip() else 0

        # Total users
        users_result = run_command('cat /etc/passwd | grep -c "/home"')
        total_users = int(users_result['output'].strip()) if users_result['success'] else 0

        # System load
        load_result = run_command('uptime | awk -F\'load average:\' \'{print $2}\' | awk \'{print $1}\' | tr -d \,')
        system_load = float(load_result['output'].strip()) if load_result['success'] and load_result['output'].strip() else 0.0

        # Memory usage
        mem_result = run_command('free | grep Mem | awk \'{print ($3/$2) * 100.0}\'')
        memory_usage = float(mem_result['output'].strip()) if mem_result['success'] and mem_result['output'].strip() else 0.0

        # CPU usage
        cpu_result = run_command('top -bn1 | grep "Cpu(s)" | awk \'{print $2}\' | tr -d \'%us,\'')
        cpu_usage = float(cpu_result['output'].strip()) if cpu_result['success'] and cpu_result['output'].strip() else 0.0

        return jsonify({
            'vpnConnections': vpn_connections,
            'rdpSessions': rdp_sessions,
            'blockedAttacks': blocked_attacks,
            'totalUsers': total_users,
            'systemLoad': round(system_load, 2),
            'memoryUsage': round(memory_usage, 1),
            'cpuUsage': round(cpu_usage, 1),
            'timestamp': datetime.now().isoformat()
        })
    except Exception as e:
        return jsonify({'error': str(e)}), 500

# VPN endpoints
@app.route('/api/vpn/status', methods=['GET'])
def get_vpn_status():
    """Get WireGuard VPN status"""
    try:
        result = run_command('sudo systemctl is-active wg-quick@wg0')
        status = result['output'].strip()
        
        return jsonify({
            'status': 'online' if status == 'active' else 'offline',
            'service': 'wg-quick@wg0'
        })
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/vpn/clients', methods=['GET'])
def get_vpn_clients():
    """Get list of VPN clients"""
    try:
        result = run_command('sudo wg show wg0 dump')
        
        if not result['success']:
            return jsonify({'error': 'Failed to get VPN clients'}), 500

        clients = []
        lines = result['output'].strip().split('\n')[1:]  # Skip header
        
        for line in lines:
            if not line:
                continue
                
            parts = line.split('\t')
            if len(parts) >= 6:
                public_key = parts[0]
                endpoint = parts[2] if parts[2] != '(none)' else 'N/A'
                allowed_ips = parts[3]
                latest_handshake = parts[4]
                rx_bytes = int(parts[5])
                tx_bytes = int(parts[6]) if len(parts) > 6 else 0
                
                # Calculate time since last handshake
                if latest_handshake != '0':
                    seconds_ago = int(datetime.now().timestamp()) - int(latest_handshake)
                    if seconds_ago < 180:  # 3 minutes
                        status = 'online'
                        handshake_text = f'{seconds_ago} секунд назад'
                    else:
                        status = 'offline'
                        handshake_text = f'{seconds_ago // 60} минут назад'
                else:
                    status = 'offline'
                    handshake_text = 'Никогда'
                
                clients.append({
                    'name': f'client-{public_key[:8]}',
                    'publicKey': f'{public_key[:16]}...{public_key[-8:]}',
                    'publicKeyFull': public_key,
                    'ip': allowed_ips.split('/')[0],
                    'endpoint': endpoint,
                    'lastHandshake': handshake_text,
                    'rxTx': f'{format_bytes(rx_bytes)} / {format_bytes(tx_bytes)}',
                    'status': status
                })
        
        return jsonify(clients)
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/vpn/control/<action>', methods=['POST'])
def control_vpn(action):
    """Control VPN service (start/stop/restart)"""
    try:
        if action not in ['start', 'stop', 'restart']:
            return jsonify({'error': 'Invalid action'}), 400

        result = run_command(f'sudo systemctl {action} wg-quick@wg0')
        
        return jsonify({
            'success': result['success'],
            'message': f'VPN {action} completed',
            'output': result['output']
        })
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/vpn/clients', methods=['POST'])
def add_vpn_client():
    """Add new VPN client"""
    try:
        data = request.json
        client_name = data.get('name')
        client_ip = data.get('ip')
        
        if not client_name or not client_ip:
            return jsonify({'error': 'Name and IP are required'}), 400

        # Generate keys
        private_key_result = run_command('wg genkey')
        if not private_key_result['success']:
            return jsonify({'error': 'Failed to generate private key'}), 500
            
        private_key = private_key_result['output'].strip()
        
        public_key_result = run_command(f'echo "{private_key}" | wg pubkey')
        if not public_key_result['success']:
            return jsonify({'error': 'Failed to generate public key'}), 500
            
        public_key = public_key_result['output'].strip()

        # Add peer to server config
        add_peer_cmd = f'sudo wg set wg0 peer {public_key} allowed-ips {client_ip}/32'
        result = run_command(add_peer_cmd)
        
        if not result['success']:
            return jsonify({'error': 'Failed to add peer'}), 500

        # Save config
        run_command('sudo wg-quick save wg0')

        return jsonify({
            'success': True,
            'message': f'Client {client_name} added successfully',
            'publicKey': public_key,
            'privateKey': private_key
        })
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/vpn/clients/<public_key>', methods=['DELETE'])
def delete_vpn_client(public_key):
    """Delete VPN client"""
    try:
        result = run_command(f'sudo wg set wg0 peer {public_key} remove')
        
        if result['success']:
            run_command('sudo wg-quick save wg0')
            return jsonify({
                'success': True,
                'message': 'Client deleted successfully'
            })
        else:
            return jsonify({'error': 'Failed to delete client'}), 500
    except Exception as e:
        return jsonify({'error': str(e)}), 500

# RDP endpoints
@app.route('/api/rdp/status', methods=['GET'])
def get_rdp_status():
    """Get xRDP status"""
    try:
        result = run_command('sudo systemctl is-active xrdp')
        status = result['output'].strip()
        
        return jsonify({
            'status': 'online' if status == 'active' else 'offline',
            'service': 'xrdp'
        })
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/rdp/sessions', methods=['GET'])
def get_rdp_sessions():
    """Get active RDP sessions"""
    try:
        result = run_command('who')
        
        sessions = []
        if result['success']:
            lines = result['output'].strip().split('\n')
            for line in lines:
                if '(:' in line:  # RDP sessions
                    parts = line.split()
                    if len(parts) >= 5:
                        sessions.append({
                            'user': parts[0],
                            'terminal': parts[1],
                            'ip': parts[4] if len(parts) > 4 else 'local',
                            'connected': f'{parts[2]} {parts[3]}',
                            'duration': 'N/A',
                            'status': 'active'
                        })
        
        return jsonify(sessions)
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/rdp/control/<action>', methods=['POST'])
def control_rdp(action):
    """Control RDP service (start/stop/restart)"""
    try:
        if action not in ['start', 'stop', 'restart']:
            return jsonify({'error': 'Invalid action'}), 400

        result = run_command(f'sudo systemctl {action} xrdp')
        
        return jsonify({
            'success': result['success'],
            'message': f'RDP {action} completed',
            'output': result['output']
        })
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/rdp/users', methods=['GET'])
def get_rdp_users():
    """Get RDP users"""
    try:
        db = SessionLocal()
        excluded_users = set(
            user.strip()
            for user in os.environ.get('RDP_USERS_EXCLUDE', 'ali').split(',')
            if user.strip()
        )

        users = []

        accounts = db.query(Account).all()
        for account in accounts:
            username = account.username
            if username in excluded_users:
                continue

            # Keep only users that currently exist on OS to avoid stale display.
            exists_result = run_command(f'getent passwd {username} >/dev/null && echo exists')
            if not exists_result['success'] or 'exists' not in exists_result['output']:
                continue

            last_login_result = run_command(f'last -1 {username} | head -1')
            last_login = 'Never'
            if last_login_result['success'] and last_login_result['output']:
                last_login_parts = last_login_result['output'].split()[3:6]
                last_login = ' '.join(last_login_parts) if last_login_parts else 'Never'

            users.append({
                'username': username,
                'group': 'Users',
                'lastLogin': last_login,
                'status': account.status.value
            })

        db.close()
        return jsonify(users)
    except Exception as e:
        return jsonify({'error': str(e)}), 500

# Security endpoints
@app.route('/api/security/fail2ban', methods=['GET'])
def get_fail2ban_stats():
    """Get Fail2ban statistics"""
    try:
        # Get banned IPs
        banned_result = run_command('sudo fail2ban-client status sshd | grep "Currently banned" | awk \'{print $4}\'')
        currently_banned = int(banned_result['output'].strip()) if banned_result['success'] and banned_result['output'].strip() else 0

        # Get total banned
        total_result = run_command('sudo fail2ban-client status sshd | grep "Total banned" | awk \'{print $4}\'')
        total_banned = int(total_result['output'].strip()) if total_result['success'] and total_result['output'].strip() else 0

        return jsonify({
            'currentlyBanned': currently_banned,
            'totalBanned': total_banned
        })
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/security/firewall', methods=['GET'])
def get_firewall_stats():
    """Get firewall statistics"""
    try:
        # Get dropped packets
        dropped_result = run_command('sudo iptables -L INPUT -v -n | grep DROP | awk \'{sum+=$1} END {print sum}\'')
        dropped = int(dropped_result['output'].strip()) if dropped_result['success'] and dropped_result['output'].strip() else 0

        # Get number of rules
        rules_result = run_command('sudo iptables -L | grep -c "^Chain"')
        rules = int(rules_result['output'].strip()) if rules_result['success'] else 0

        return jsonify({
            'droppedPackets': dropped,
            'activeRules': rules
        })
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/security/banned-ips', methods=['GET'])
def get_banned_ips():
    """Get list of banned IPs from Fail2ban"""
    try:
        result = run_command('sudo fail2ban-client status sshd | grep "Banned IP list" | cut -d: -f2')
        
        banned_ips = []
        if result['success'] and result['output'].strip():
            ips = result['output'].strip().split()
            for ip in ips:
                banned_ips.append({
                    'ip': ip,
                    'reason': 'SSH brute force',
                    'time': 'N/A'
                })
        
        return jsonify(banned_ips)
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/security/firewall-rules', methods=['GET'])
def get_firewall_rules():
    """Get firewall rules"""
    try:
        result = run_command('sudo iptables -L INPUT -v -n --line-numbers')
        
        rules = []
        if result['success'] and result['output']:
            lines = result['output'].strip().split('\n')
            # Skip first 2 lines (headers)
            for line in lines[2:]:
                if not line.strip():
                    continue
                
                # Parse iptables output
                # Format: num pkts bytes target prot opt in out source destination
                parts = line.split(None, 10)  # Split by whitespace, max 11 parts
                
                if len(parts) >= 4:
                    num = parts[0]
                    pkts = parts[1]
                    bytes_val = parts[2]
                    target = parts[3]
                    
                    # Build rule description
                    rule_parts = []
                    if len(parts) > 3:
                        rule_parts.append(target)  # target (ACCEPT, DROP, etc)
                    if len(parts) > 4:
                        rule_parts.append(parts[4])  # protocol
                    if len(parts) > 9:
                        rule_parts.append(f'from {parts[8]}')  # source
                        rule_parts.append(f'to {parts[9]}')  # destination
                    if len(parts) > 10:
                        rule_parts.append(parts[10])  # extra info
                    
                    rule_desc = ' '.join(rule_parts)
                    
                    rules.append({
                        'chain': 'INPUT',
                        'rule': rule_desc[:100],  # Limit length
                        'packets': pkts,
                        'bytes': bytes_val
                    })
                    
                    # Limit to 15 rules
                    if len(rules) >= 15:
                        break
        
        return jsonify(rules)
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/security/unban/<ip>', methods=['POST'])
def unban_ip(ip):
    """Unban an IP address"""
    try:
        result = run_command(f'sudo fail2ban-client set sshd unbanip {ip}')
        
        if result['success']:
            return jsonify({
                'success': True,
                'message': f'IP {ip} unbanned successfully'
            })
        else:
            return jsonify({
                'success': False,
                'message': result['error']
            }), 500
    except Exception as e:
        return jsonify({'error': str(e)}), 500

# Accounts endpoints
@app.route('/api/accounts', methods=['GET'])
def get_accounts():
    """Get list of accounts with optional filtering."""
    try:
        db = SessionLocal()
        search = request.args.get('search', '')
        status = request.args.get('status', 'all')
        vpn_status = request.args.get('vpnStatus', 'all')
        
        service = AccountService(db)
        accounts = service.get_accounts(
            search=search if search else None,
            status=status,
            vpn_status=vpn_status
        )
        
        result = []
        for account in accounts:
            vpn_client = None
            if account.active_vpn_client_id:
                vpn_client = db.query(VPNClient).filter(
                    VPNClient.id == account.active_vpn_client_id
                ).first()
            
            result.append({
                'id': account.id,
                'username': account.username,
                'email': account.email,
                'status': account.status.value,
                'vpnStatus': vpn_client.status.value if vpn_client else 'offline',
                'vpnIp': vpn_client.ip_address if vpn_client else None,
                'createdAt': account.created_at.isoformat()
            })
        
        db.close()
        return jsonify(result)
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/accounts/<account_id>', methods=['GET'])
def get_account(account_id):
    """Get account details."""
    try:
        db = SessionLocal()
        service = AccountService(db)
        account = service.get_account_detail(account_id)
        
        vpn_client = None
        if account.active_vpn_client_id:
            vpn_client = db.query(VPNClient).filter(
                VPNClient.id == account.active_vpn_client_id
            ).first()
        
        result = {
            'id': account.id,
            'username': account.username,
            'email': account.email,
            'status': account.status.value,
            'vpnStatus': vpn_client.status.value if vpn_client else 'offline',
            'vpnIp': vpn_client.ip_address if vpn_client else None,
            'createdAt': account.created_at.isoformat(),
            'passwordHash': '***'
        }
        
        db.close()
        return jsonify(result)
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/accounts', methods=['POST'])
def create_account():
    """Create new account."""
    try:
        data = request.json
        username = data.get('username')
        email = data.get('email')
        password = data.get('password')
        
        if not username or not email:
            return jsonify({'error': 'Username and email required'}), 400
        
        db = SessionLocal()
        
        # Initialize SSH client if needed
        ssh_client = None
        try:
            ssh_client = SSHClient(SSH_HOST, SSH_USER, SSH_KEY)
            ssh_client.connect()
        except Exception as e:
            app.logger.warning(f"SSH connection failed: {e}, using mock mode")
            ssh_client = None
        
        service = AccountService(db, ssh_client)
        account = service.create_account(username, email, password)
        
        if ssh_client:
            ssh_client.disconnect()
        
        vpn_client = db.query(VPNClient).filter(
            VPNClient.id == account.active_vpn_client_id
        ).first()
        
        result = {
            'id': account.id,
            'username': account.username,
            'email': account.email,
            'status': account.status.value,
            'vpnStatus': vpn_client.status.value if vpn_client else 'offline',
            'vpnIp': vpn_client.ip_address if vpn_client else None,
            'createdAt': account.created_at.isoformat()
        }
        
        db.close()
        return jsonify(result), 201
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/accounts/<account_id>', methods=['DELETE'])
def delete_account(account_id):
    """Delete account."""
    try:
        db = SessionLocal()
        
        ssh_client = None
        try:
            ssh_client = SSHClient(SSH_HOST, SSH_USER, SSH_KEY)
            ssh_client.connect()
        except Exception as e:
            app.logger.warning(f"SSH connection failed: {e}")
            ssh_client = None
        
        service = AccountService(db, ssh_client)
        service.delete_account(account_id)
        
        if ssh_client:
            ssh_client.disconnect()
        
        db.close()
        return jsonify({'success': True, 'message': 'Account deleted'})
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/accounts/<account_id>/password/reset', methods=['POST'])
def reset_password(account_id):
    """Reset account password."""
    try:
        data = request.json or {}
        manual_password = data.get('password')

        db = SessionLocal()
        service = AccountService(db)
        new_password = service.reset_password(account_id, manual_password)
        db.close()
        
        return jsonify({'password': new_password})
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/accounts/<account_id>/history', methods=['GET'])
def get_account_history(account_id):
    """Get account history (VPN, RDP, password)."""
    try:
        db = SessionLocal()
        service = AccountService(db)
        history = service.get_account_history(account_id)
        db.close()
        
        return jsonify(history)
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/accounts/<account_id>/vpn-config', methods=['GET'])
def download_vpn_config(account_id):
    """Download VPN configuration file."""
    try:
        db = SessionLocal()
        service = AccountService(db)
        account = service.get_account_detail(account_id)
        config = service.download_vpn_config(account_id)
        db.close()

        safe_username = re.sub(r'[^a-zA-Z0-9_-]', '', account.username)[:20] or account_id[:8]
        filename = f'wg-{safe_username}-{time.time_ns() // 1_000_000}.conf'
        
        return config, 200, {'Content-Type': 'text/plain', 'Content-Disposition': f'attachment; filename={filename}'}
    except Exception as e:
        return jsonify({'error': str(e)}), 500

# Utility functions
def format_bytes(bytes_value):
    """Format bytes to human readable format"""
    for unit in ['B', 'KB', 'MB', 'GB', 'TB']:
        if bytes_value < 1024.0:
            return f"{bytes_value:.2f} {unit}"
        bytes_value /= 1024.0
    return f"{bytes_value:.2f} PB"

@app.route('/api/grafana/panel-preview', methods=['GET'])
def get_grafana_panel_preview():
    """Proxy Grafana panel render as PNG without exposing API key to frontend."""
    dashboard_uid = request.args.get('uid')
    panel_id = request.args.get('panelId')
    dashboard_slug = request.args.get('dashboard', 'preview')

    if not dashboard_uid or not panel_id:
        return jsonify({'error': 'uid and panelId are required'}), 400

    params = {
        'orgId': request.args.get('orgId', '1'),
        'panelId': panel_id,
        'from': request.args.get('from', 'now-30m'),
        'to': request.args.get('to', 'now'),
        'width': request.args.get('width', '900'),
        'height': request.args.get('height', '420'),
        'tz': request.args.get('tz', 'UTC')
    }

    render_url = f"{GRAFANA_URL}/render/d-solo/{dashboard_uid}/{dashboard_slug}?{urlencode(params)}"
    headers = {}
    if GRAFANA_API_KEY:
        headers['Authorization'] = f'Bearer {GRAFANA_API_KEY}'

    try:
        req = Request(render_url, headers=headers, method='GET')
        with urlopen(req, timeout=20) as grafana_response:
            content = grafana_response.read()
            content_type = grafana_response.headers.get('Content-Type', 'image/png')
            status_code = getattr(grafana_response, 'status', 200)

            return Response(
                content,
                status=status_code,
                content_type=content_type,
                headers={
                    'Cache-Control': 'public, max-age=20'
                }
            )
    except HTTPError as e:
        app.logger.warning(f"Grafana render HTTP error: {e.code}")
        return jsonify({'error': f'Grafana render failed with status {e.code}'}), 502
    except URLError as e:
        app.logger.warning(f"Grafana render URL error: {e.reason}")
        return jsonify({'error': 'Unable to reach Grafana render service'}), 502
    except Exception as e:
        app.logger.warning(f"Grafana render unexpected error: {e}")
        return jsonify({'error': 'Grafana preview unavailable'}), 502

# Health check
@app.route('/', methods=['GET'])
def api_root():
    """API root endpoint for direct port checks."""
    return jsonify({
        'service': 'DiplomVPN Admin API',
        'status': 'ok',
        'health': '/api/health'
    })

@app.route('/api/health', methods=['GET'])
def health_check():
    """API health check"""
    return jsonify({
        'status': 'healthy',
        'timestamp': datetime.now().isoformat()
    })

if __name__ == '__main__':
    # Run on all interfaces, port 5000
    app.run(host='0.0.0.0', port=5000, debug=True)
