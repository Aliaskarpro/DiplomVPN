#!/usr/bin/env python3
"""
VPN & RDP Admin Panel API Server - MOCK VERSION
Mock version for local testing without real server
"""

from flask import Flask, jsonify, request
from flask_cors import CORS
import random
from datetime import datetime, timedelta

app = Flask(__name__)
CORS(app)

# Mock data
mock_vpn_clients = [
    {
        'name': 'client1',
        'ip': '10.0.0.2',
        'publicKey': 'ABC123...XYZ789',
        'lastHandshake': '30 секунд назад',
        'rxTx': '1.2 GB / 850 MB',
        'status': 'online'
    },
    {
        'name': 'client2',
        'ip': '10.0.0.3',
        'publicKey': 'DEF456...UVW123',
        'lastHandshake': '1 минуту назад',
        'rxTx': '500 MB / 300 MB',
        'status': 'online'
    },
    {
        'name': 'client3',
        'ip': '10.0.0.4',
        'publicKey': 'GHI789...RST456',
        'lastHandshake': '5 минут назад',
        'rxTx': '2.1 GB / 1.5 GB',
        'status': 'offline'
    },
    {
        'name': 'client4',
        'ip': '10.0.0.5',
        'publicKey': 'JKL012...MNO789',
        'lastHandshake': '45 секунд назад',
        'rxTx': '3.5 GB / 2.8 GB',
        'status': 'online'
    }
]

mock_rdp_sessions = [
    {
        'user': 'admin',
        'ip': '192.168.1.50',
        'connected': '10:30 AM',
        'duration': '2 часа 15 минут',
        'status': 'active'
    },
    {
        'user': 'user1',
        'ip': '192.168.1.51',
        'connected': '11:45 AM',
        'duration': '1 час 5 минут',
        'status': 'active'
    }
]

mock_rdp_users = [
    {
        'username': 'admin',
        'group': 'Administrators',
        'lastLogin': '2026-04-19 10:30',
        'status': 'active'
    },
    {
        'username': 'user1',
        'group': 'Remote Desktop Users',
        'lastLogin': '2026-04-19 11:45',
        'status': 'active'
    },
    {
        'username': 'user2',
        'group': 'Remote Desktop Users',
        'lastLogin': '2026-04-18 15:20',
        'status': 'inactive'
    }
]

mock_users = [
    {
        'name': 'Admin User',
        'email': 'admin@example.com',
        'vpnAccess': True,
        'rdpAccess': True,
        'role': 'Administrator',
        'status': 'active'
    },
    {
        'name': 'John Doe',
        'email': 'john@example.com',
        'vpnAccess': True,
        'rdpAccess': False,
        'role': 'User',
        'status': 'active'
    },
    {
        'name': 'Jane Smith',
        'email': 'jane@example.com',
        'vpnAccess': True,
        'rdpAccess': True,
        'role': 'User',
        'status': 'active'
    }
]

mock_activities = [
    {
        'type': 'success',
        'icon': 'fa-user-plus',
        'title': 'Новое VPN подключение',
        'description': 'Пользователь client1 подключился к VPN',
        'time': '2 минуты назад'
    },
    {
        'type': 'danger',
        'icon': 'fa-ban',
        'title': 'IP заблокирован',
        'description': 'IP 192.168.1.100 заблокирован Fail2ban',
        'time': '15 минут назад'
    },
    {
        'type': 'info',
        'icon': 'fa-desktop',
        'title': 'RDP сессия завершена',
        'description': 'Пользователь admin завершил RDP сессию',
        'time': '1 час назад'
    },
    {
        'type': 'success',
        'icon': 'fa-shield-alt',
        'title': 'Система обновлена',
        'description': 'Установлены обновления безопасности',
        'time': '3 часа назад'
    }
]

# Dashboard endpoints
@app.route('/api/dashboard', methods=['GET'])
def get_dashboard_data():
    """Get dashboard statistics"""
    return jsonify({
        'vpnConnections': len([c for c in mock_vpn_clients if c['status'] == 'online']),
        'rdpSessions': len(mock_rdp_sessions),
        'blockedAttacks': 8247,
        'totalUsers': len(mock_users),
        'activities': mock_activities,
        'timestamp': datetime.now().isoformat()
    })

# VPN endpoints
@app.route('/api/vpn/status', methods=['GET'])
def get_vpn_status():
    """Get WireGuard VPN status"""
    return jsonify({
        'status': 'online',
        'service': 'wg-quick@wg0'
    })

@app.route('/api/vpn/clients', methods=['GET'])
def get_vpn_clients():
    """Get list of VPN clients"""
    return jsonify(mock_vpn_clients)

@app.route('/api/vpn/control/<action>', methods=['POST'])
def control_vpn(action):
    """Control VPN service (start/stop/restart)"""
    if action not in ['start', 'stop', 'restart']:
        return jsonify({'error': 'Invalid action'}), 400

    return jsonify({
        'success': True,
        'message': f'VPN {action} completed',
        'output': f'Mock: VPN service {action}ed successfully'
    })

@app.route('/api/vpn/clients', methods=['POST'])
def add_vpn_client():
    """Add new VPN client"""
    data = request.json
    client_name = data.get('name')
    client_ip = data.get('ip')
    
    if not client_name or not client_ip:
        return jsonify({'error': 'Name and IP are required'}), 400

    # Generate mock keys
    public_key = f'{client_name.upper()}123...XYZ789'
    private_key = f'{client_name.upper()}ABC...DEF456'

    # Add to mock data
    new_client = {
        'name': client_name,
        'ip': client_ip,
        'publicKey': public_key,
        'lastHandshake': 'Никогда',
        'rxTx': '0 B / 0 B',
        'status': 'offline'
    }
    mock_vpn_clients.append(new_client)

    return jsonify({
        'success': True,
        'message': f'Client {client_name} added successfully',
        'publicKey': public_key,
        'privateKey': private_key
    })

@app.route('/api/vpn/clients/<public_key>', methods=['DELETE'])
def delete_vpn_client(public_key):
    """Delete VPN client"""
    global mock_vpn_clients
    mock_vpn_clients = [c for c in mock_vpn_clients if c['publicKey'] != public_key]
    
    return jsonify({
        'success': True,
        'message': 'Client deleted successfully'
    })

# RDP endpoints
@app.route('/api/rdp/status', methods=['GET'])
def get_rdp_status():
    """Get xRDP status"""
    return jsonify({
        'status': 'online',
        'service': 'xrdp'
    })

@app.route('/api/rdp/sessions', methods=['GET'])
def get_rdp_sessions():
    """Get active RDP sessions"""
    return jsonify(mock_rdp_sessions)

@app.route('/api/rdp/control/<action>', methods=['POST'])
def control_rdp(action):
    """Control RDP service (start/stop/restart)"""
    if action not in ['start', 'stop', 'restart']:
        return jsonify({'error': 'Invalid action'}), 400

    return jsonify({
        'success': True,
        'message': f'RDP {action} completed',
        'output': f'Mock: RDP service {action}ed successfully'
    })

@app.route('/api/rdp/users', methods=['GET'])
def get_rdp_users():
    """Get RDP users"""
    return jsonify(mock_rdp_users)

@app.route('/api/rdp/sessions/<user>', methods=['DELETE'])
def terminate_rdp_session(user):
    """Terminate RDP session"""
    global mock_rdp_sessions
    mock_rdp_sessions = [s for s in mock_rdp_sessions if s['user'] != user]
    
    return jsonify({
        'success': True,
        'message': f'Session for {user} terminated'
    })

# Users endpoints
@app.route('/api/users', methods=['GET'])
def get_users():
    """Get all users"""
    return jsonify(mock_users)

# Security endpoints
@app.route('/api/security/fail2ban', methods=['GET'])
def get_fail2ban_stats():
    """Get Fail2ban statistics"""
    return jsonify({
        'currentlyBanned': 12,
        'totalBanned': 59
    })

@app.route('/api/security/firewall', methods=['GET'])
def get_firewall_stats():
    """Get firewall statistics"""
    return jsonify({
        'droppedPackets': 8247,
        'activeRules': 45
    })

# Health check
@app.route('/api/health', methods=['GET'])
def health_check():
    """API health check"""
    return jsonify({
        'status': 'healthy',
        'mode': 'mock',
        'timestamp': datetime.now().isoformat()
    })

# Root endpoint
@app.route('/')
def root():
    """Root endpoint"""
    return jsonify({
        'name': 'VPN & RDP Admin Panel API',
        'version': '1.0.0',
        'mode': 'mock',
        'endpoints': {
            'dashboard': '/api/dashboard',
            'vpn': '/api/vpn/*',
            'rdp': '/api/rdp/*',
            'security': '/api/security/*',
            'health': '/api/health'
        }
    })

if __name__ == '__main__':
    print("=" * 50)
    print("  VPN & RDP Admin Panel API - MOCK MODE")
    print("=" * 50)
    print("")
    print("🚀 Starting server on http://localhost:5000")
    print("📊 API endpoints available at http://localhost:5000/api")
    print("💡 This is a MOCK version for testing")
    print("")
    print("Press Ctrl+C to stop")
    print("")
    
    # Run on all interfaces, port 5000
    app.run(host='0.0.0.0', port=5000, debug=True)
