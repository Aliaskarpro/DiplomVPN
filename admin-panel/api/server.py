#!/usr/bin/env python3
"""
VPN & RDP Admin Panel API Server
Provides REST API for managing VPN and RDP services
"""

from flask import Flask, jsonify, request
from flask_cors import CORS
import subprocess
import json
import os
from datetime import datetime

app = Flask(__name__)
CORS(app)  # Enable CORS for frontend

# Configuration
WIREGUARD_CONFIG = '/etc/wireguard/wg0.conf'
WIREGUARD_CLIENTS_DIR = '/etc/wireguard/clients'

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

        return jsonify({
            'vpnConnections': vpn_connections,
            'rdpSessions': rdp_sessions,
            'blockedAttacks': blocked_attacks,
            'totalUsers': total_users,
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
        result = run_command('getent group | grep -E "sudo|wheel|rdp"')
        
        users = []
        # This is a simplified version - you may want to enhance this
        user_result = run_command('cat /etc/passwd | grep "/home"')
        
        if user_result['success']:
            lines = user_result['output'].strip().split('\n')
            for line in lines:
                parts = line.split(':')
                if len(parts) >= 6:
                    username = parts[0]
                    
                    # Check last login
                    last_login_result = run_command(f'last -1 {username} | head -1')
                    last_login = 'Never'
                    if last_login_result['success'] and last_login_result['output']:
                        last_login = last_login_result['output'].split()[3:6]
                        last_login = ' '.join(last_login) if last_login else 'Never'
                    
                    users.append({
                        'username': username,
                        'group': 'Users',
                        'lastLogin': last_login,
                        'status': 'active'
                    })
        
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

# Utility functions
def format_bytes(bytes_value):
    """Format bytes to human readable format"""
    for unit in ['B', 'KB', 'MB', 'GB', 'TB']:
        if bytes_value < 1024.0:
            return f"{bytes_value:.2f} {unit}"
        bytes_value /= 1024.0
    return f"{bytes_value:.2f} PB"

# Health check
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
