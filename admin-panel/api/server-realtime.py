#!/usr/bin/env python3
"""
VPN & RDP Admin Panel API Server with Real-time WebSocket Support
Provides REST API and WebSocket connections for real-time monitoring
"""

from flask import Flask, jsonify, request, session
from flask_cors import CORS
from flask_socketio import SocketIO, emit
from flask_limiter import Limiter
from flask_limiter.util import get_remote_address
import subprocess
import json
import os
import hashlib
import secrets
from datetime import datetime, timedelta
from functools import wraps
import threading
import time

app = Flask(__name__)
app.config['SECRET_KEY'] = secrets.token_hex(32)
CORS(app, resources={r"/*": {"origins": "*"}})

# Initialize SocketIO for real-time updates
socketio = SocketIO(app, cors_allowed_origins="*", async_mode='threading')

# Rate limiting for security
limiter = Limiter(
    app=app,
    key_func=get_remote_address,
    default_limits=["200 per day", "50 per hour"],
    storage_uri="memory://"
)

# Configuration
CONFIG = {
    'WIREGUARD_CONFIG': '/etc/wireguard/wg0.conf',
    'WIREGUARD_CLIENTS_DIR': '/etc/wireguard/clients',
    'MAX_LOGIN_ATTEMPTS': 5,
    'LOCKOUT_DURATION': 300,  # 5 minutes
    'SESSION_TIMEOUT': 3600,  # 1 hour
    'REALTIME_UPDATE_INTERVAL': 5  # seconds
}

# In-memory storage (use Redis in production)
login_attempts = {}
active_sessions = {}
banned_ips = set()

# ============================================
# SECURITY & AUTHENTICATION
# ============================================

def hash_password(password):
    """Hash password with SHA-256"""
    return hashlib.sha256(password.encode()).hexdigest()

def check_auth(username, password):
    """Check if username/password is valid"""
    # TODO: Replace with database lookup
    users = {
        'admin': hash_password('Admin2026!'),
        'operator': hash_password('Operator2026!')
    }
    return users.get(username) == hash_password(password)

def check_ip_banned(ip):
    """Check if IP is banned"""
    return ip in banned_ips

def record_failed_login(ip):
    """Record failed login attempt"""
    if ip not in login_attempts:
        login_attempts[ip] = {'count': 0, 'first_attempt': datetime.now()}
    
    login_attempts[ip]['count'] += 1
    
    # Ban IP if too many attempts
    if login_attempts[ip]['count'] >= CONFIG['MAX_LOGIN_ATTEMPTS']:
        banned_ips.add(ip)
        return True
    return False

def clear_old_attempts():
    """Clear old login attempts"""
    now = datetime.now()
    to_remove = []
    
    for ip, data in login_attempts.items():
        if (now - data['first_attempt']).seconds > CONFIG['LOCKOUT_DURATION']:
            to_remove.append(ip)
    
    for ip in to_remove:
        del login_attempts[ip]
        if ip in banned_ips:
            banned_ips.remove(ip)

def require_auth(f):
    """Decorator to require authentication"""
    @wraps(f)
    def decorated_function(*args, **kwargs):
        # Check if authenticated
        if 'user' not in session:
            return jsonify({'error': 'Authentication required'}), 401
        
        # Check session timeout
        if 'last_activity' in session:
            last_activity = datetime.fromisoformat(session['last_activity'])
            if (datetime.now() - last_activity).seconds > CONFIG['SESSION_TIMEOUT']:
                session.clear()
                return jsonify({'error': 'Session expired'}), 401
        
        session['last_activity'] = datetime.now().isoformat()
        return f(*args, **kwargs)
    return decorated_function

# ============================================
# AUTHENTICATION ENDPOINTS
# ============================================

@app.route('/api/auth/login', methods=['POST'])
@limiter.limit("5 per minute")
def login():
    """Login endpoint with brute-force protection"""
    clear_old_attempts()
    
    ip = get_remote_address()
    
    # Check if IP is banned
    if check_ip_banned(ip):
        return jsonify({
            'error': 'Too many failed attempts. Try again later.'
        }), 429
    
    data = request.json
    username = data.get('username')
    password = data.get('password')
    
    if not username or not password:
        return jsonify({'error': 'Username and password required'}), 400
    
    if check_auth(username, password):
        # Clear failed attempts
        if ip in login_attempts:
            del login_attempts[ip]
        
        # Create session
        session['user'] = username
        session['last_activity'] = datetime.now().isoformat()
        session_token = secrets.token_hex(32)
        active_sessions[session_token] = {
            'user': username,
            'ip': ip,
            'created': datetime.now()
        }
        
        return jsonify({
            'success': True,
            'user': username,
            'token': session_token
        })
    else:
        # Record failed attempt
        is_banned = record_failed_login(ip)
        
        if is_banned:
            return jsonify({
                'error': 'Too many failed attempts. IP banned for 5 minutes.'
            }), 429
        
        attempts_left = CONFIG['MAX_LOGIN_ATTEMPTS'] - login_attempts[ip]['count']
        return jsonify({
            'error': f'Invalid credentials. {attempts_left} attempts remaining.'
        }), 401

@app.route('/api/auth/logout', methods=['POST'])
def logout():
    """Logout endpoint"""
    session.clear()
    return jsonify({'success': True})

@app.route('/api/auth/check', methods=['GET'])
def check_auth_status():
    """Check if user is authenticated"""
    if 'user' in session:
        return jsonify({
            'authenticated': True,
            'user': session['user']
        })
    return jsonify({'authenticated': False}), 401

# ============================================
# HELPER FUNCTIONS
# ============================================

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

def format_bytes(bytes_value):
    """Format bytes to human readable format"""
    for unit in ['B', 'KB', 'MB', 'GB', 'TB']:
        if bytes_value < 1024.0:
            return f"{bytes_value:.2f} {unit}"
        bytes_value /= 1024.0
    return f"{bytes_value:.2f} PB"

# ============================================
# REAL-TIME DATA COLLECTION
# ============================================

def collect_system_stats():
    """Collect all system statistics"""
    try:
        # VPN connections
        vpn_result = run_command('sudo wg show wg0 | grep peer | wc -l')
        vpn_connections = int(vpn_result['output'].strip()) if vpn_result['success'] else 0

        # RDP sessions
        rdp_result = run_command('who | grep -c "(:0)"')
        rdp_sessions = int(rdp_result['output'].strip()) if rdp_result['success'] else 0

        # Blocked attacks
        blocked_result = run_command('sudo iptables -L INPUT -v -n | grep DROP | awk \'{sum+=$1} END {print sum}\'')
        blocked_attacks = int(blocked_result['output'].strip()) if blocked_result['success'] and blocked_result['output'].strip() else 0

        # System load
        load_result = run_command('uptime | awk -F\'load average:\' \'{print $2}\' | awk \'{print $1}\' | tr -d \',\'')
        system_load = float(load_result['output'].strip()) if load_result['success'] and load_result['output'].strip() else 0.0

        # Memory usage
        mem_result = run_command('free | grep Mem | awk \'{print ($3/$2) * 100.0}\'')
        memory_usage = float(mem_result['output'].strip()) if mem_result['success'] and mem_result['output'].strip() else 0.0

        # CPU usage
        cpu_result = run_command('top -bn1 | grep "Cpu(s)" | awk \'{print $2}\' | tr -d \'%us,\'')
        cpu_usage = float(cpu_result['output'].strip()) if cpu_result['success'] and cpu_result['output'].strip() else 0.0

        return {
            'vpnConnections': vpn_connections,
            'rdpSessions': rdp_sessions,
            'blockedAttacks': blocked_attacks,
            'systemLoad': round(system_load, 2),
            'memoryUsage': round(memory_usage, 1),
            'cpuUsage': round(cpu_usage, 1),
            'timestamp': datetime.now().isoformat()
        }
    except Exception as e:
        print(f"Error collecting stats: {e}")
        return None

# ============================================
# WEBSOCKET EVENTS
# ============================================

@socketio.on('connect')
def handle_connect():
    """Handle WebSocket connection"""
    print(f'Client connected: {request.sid}')
    emit('connection_response', {'status': 'connected'})

@socketio.on('disconnect')
def handle_disconnect():
    """Handle WebSocket disconnection"""
    print(f'Client disconnected: {request.sid}')

@socketio.on('subscribe_stats')
def handle_subscribe_stats():
    """Client subscribes to real-time stats"""
    print(f'Client {request.sid} subscribed to stats')
    # Send initial data
    stats = collect_system_stats()
    if stats:
        emit('stats_update', stats)

def broadcast_stats():
    """Broadcast stats to all connected clients"""
    while True:
        try:
            stats = collect_system_stats()
            if stats:
                socketio.emit('stats_update', stats)
            time.sleep(CONFIG['REALTIME_UPDATE_INTERVAL'])
        except Exception as e:
            print(f"Error broadcasting stats: {e}")
            time.sleep(CONFIG['REALTIME_UPDATE_INTERVAL'])

# Start background thread for broadcasting
def start_background_tasks():
    """Start background tasks"""
    stats_thread = threading.Thread(target=broadcast_stats, daemon=True)
    stats_thread.start()

# ============================================
# DASHBOARD ENDPOINTS
# ============================================

@app.route('/api/dashboard', methods=['GET'])
@require_auth
def get_dashboard_data():
    """Get dashboard statistics"""
    try:
        stats = collect_system_stats()
        if stats:
            # Add total users
            users_result = run_command('cat /etc/passwd | grep -c "/home"')
            stats['totalUsers'] = int(users_result['output'].strip()) if users_result['success'] else 0
            return jsonify(stats)
        return jsonify({'error': 'Failed to collect stats'}), 500
    except Exception as e:
        return jsonify({'error': str(e)}), 500

# ============================================
# VPN ENDPOINTS
# ============================================

@app.route('/api/vpn/status', methods=['GET'])
@require_auth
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
@require_auth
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
                        handshake_text = f'{seconds_ago} сек назад'
                    else:
                        status = 'offline'
                        handshake_text = f'{seconds_ago // 60} мин назад'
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
@require_auth
@limiter.limit("10 per minute")
def control_vpn(action):
    """Control VPN service (start/stop/restart)"""
    try:
        if action not in ['start', 'stop', 'restart']:
            return jsonify({'error': 'Invalid action'}), 400

        result = run_command(f'sudo systemctl {action} wg-quick@wg0')
        
        # Emit event to all clients
        socketio.emit('vpn_status_changed', {
            'action': action,
            'timestamp': datetime.now().isoformat()
        })
        
        return jsonify({
            'success': result['success'],
            'message': f'VPN {action} completed',
            'output': result['output']
        })
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/vpn/clients', methods=['POST'])
@require_auth
@limiter.limit("10 per minute")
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

        # Emit event
        socketio.emit('vpn_client_added', {
            'name': client_name,
            'ip': client_ip,
            'timestamp': datetime.now().isoformat()
        })

        return jsonify({
            'success': True,
            'message': f'Client {client_name} added successfully',
            'publicKey': public_key,
            'privateKey': private_key
        })
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/vpn/clients/<public_key>', methods=['DELETE'])
@require_auth
@limiter.limit("10 per minute")
def delete_vpn_client(public_key):
    """Delete VPN client"""
    try:
        result = run_command(f'sudo wg set wg0 peer {public_key} remove')
        
        if result['success']:
            run_command('sudo wg-quick save wg0')
            
            # Emit event
            socketio.emit('vpn_client_deleted', {
                'publicKey': public_key,
                'timestamp': datetime.now().isoformat()
            })
            
            return jsonify({
                'success': True,
                'message': 'Client deleted successfully'
            })
        else:
            return jsonify({'error': 'Failed to delete client'}), 500
    except Exception as e:
        return jsonify({'error': str(e)}), 500

# ============================================
# RDP ENDPOINTS
# ============================================

@app.route('/api/rdp/status', methods=['GET'])
@require_auth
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
@require_auth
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
@require_auth
@limiter.limit("10 per minute")
def control_rdp(action):
    """Control RDP service (start/stop/restart)"""
    try:
        if action not in ['start', 'stop', 'restart']:
            return jsonify({'error': 'Invalid action'}), 400

        result = run_command(f'sudo systemctl {action} xrdp')
        
        # Emit event
        socketio.emit('rdp_status_changed', {
            'action': action,
            'timestamp': datetime.now().isoformat()
        })
        
        return jsonify({
            'success': result['success'],
            'message': f'RDP {action} completed',
            'output': result['output']
        })
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/rdp/users', methods=['GET'])
@require_auth
def get_rdp_users():
    """Get RDP users"""
    try:
        excluded_users = set(
            user.strip()
            for user in os.environ.get('RDP_USERS_EXCLUDE', 'ali').split(',')
            if user.strip()
        )

        users = []
        user_result = run_command('cat /etc/passwd | grep "/home"')
        
        if user_result['success']:
            lines = user_result['output'].strip().split('\n')
            for line in lines:
                parts = line.split(':')
                if len(parts) >= 6:
                    username = parts[0]
                    if username in excluded_users:
                        continue
                    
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

# ============================================
# SECURITY ENDPOINTS
# ============================================

@app.route('/api/security/fail2ban', methods=['GET'])
@require_auth
def get_fail2ban_stats():
    """Get Fail2ban statistics"""
    try:
        banned_result = run_command('sudo fail2ban-client status sshd 2>/dev/null | grep "Currently banned" | awk \'{print $4}\'')
        currently_banned = int(banned_result['output'].strip()) if banned_result['success'] and banned_result['output'].strip() else 0

        total_result = run_command('sudo fail2ban-client status sshd 2>/dev/null | grep "Total banned" | awk \'{print $4}\'')
        total_banned = int(total_result['output'].strip()) if total_result['success'] and total_result['output'].strip() else 0

        return jsonify({
            'currentlyBanned': currently_banned,
            'totalBanned': total_banned
        })
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/security/firewall', methods=['GET'])
@require_auth
def get_firewall_stats():
    """Get firewall statistics"""
    try:
        dropped_result = run_command('sudo iptables -L INPUT -v -n | grep DROP | awk \'{sum+=$1} END {print sum}\'')
        dropped = int(dropped_result['output'].strip()) if dropped_result['success'] and dropped_result['output'].strip() else 0

        rules_result = run_command('sudo iptables -L | grep -c "^Chain"')
        rules = int(rules_result['output'].strip()) if rules_result['success'] else 0

        return jsonify({
            'droppedPackets': dropped,
            'activeRules': rules
        })
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/security/banned-ips', methods=['GET'])
@require_auth
def get_banned_ips():
    """Get list of banned IPs from Fail2ban"""
    try:
        result = run_command('sudo fail2ban-client status sshd 2>/dev/null | grep "Banned IP list" | cut -d: -f2')
        
        banned_ips_list = []
        if result['success'] and result['output'].strip():
            ips = result['output'].strip().split()
            for ip in ips:
                banned_ips_list.append({
                    'ip': ip,
                    'reason': 'SSH brute force',
                    'time': 'N/A'
                })
        
        return jsonify(banned_ips_list)
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/security/firewall-rules', methods=['GET'])
@require_auth
def get_firewall_rules():
    """Get firewall rules"""
    try:
        result = run_command('sudo iptables -L INPUT -v -n --line-numbers')
        
        rules = []
        if result['success'] and result['output']:
            lines = result['output'].strip().split('\n')
            for line in lines[2:]:
                if not line.strip():
                    continue
                
                parts = line.split(None, 10)
                
                if len(parts) >= 4:
                    num = parts[0]
                    pkts = parts[1]
                    bytes_val = parts[2]
                    target = parts[3]
                    
                    rule_parts = []
                    if len(parts) > 3:
                        rule_parts.append(target)
                    if len(parts) > 4:
                        rule_parts.append(parts[4])
                    if len(parts) > 9:
                        rule_parts.append(f'from {parts[8]}')
                        rule_parts.append(f'to {parts[9]}')
                    if len(parts) > 10:
                        rule_parts.append(parts[10])
                    
                    rule_desc = ' '.join(rule_parts)
                    
                    rules.append({
                        'chain': 'INPUT',
                        'rule': rule_desc[:100],
                        'packets': pkts,
                        'bytes': bytes_val
                    })
                    
                    if len(rules) >= 15:
                        break
        
        return jsonify(rules)
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/api/security/unban/<ip>', methods=['POST'])
@require_auth
@limiter.limit("10 per minute")
def unban_ip(ip):
    """Unban an IP address"""
    try:
        result = run_command(f'sudo fail2ban-client set sshd unbanip {ip}')
        
        if result['success']:
            socketio.emit('ip_unbanned', {
                'ip': ip,
                'timestamp': datetime.now().isoformat()
            })
            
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

# ============================================
# HEALTH CHECK
# ============================================

@app.route('/api/health', methods=['GET'])
def health_check():
    """API health check"""
    return jsonify({
        'status': 'healthy',
        'timestamp': datetime.now().isoformat(),
        'version': '2.0.0'
    })

@app.route('/api/info', methods=['GET'])
def get_info():
    """Get API information"""
    return jsonify({
        'name': 'VPN & RDP Admin Panel API',
        'version': '2.0.0',
        'features': [
            'Real-time WebSocket updates',
            'Brute-force protection',
            'Rate limiting',
            'Session management',
            'VPN management',
            'RDP management',
            'Security monitoring'
        ]
    })

# ============================================
# ERROR HANDLERS
# ============================================

@app.errorhandler(429)
def ratelimit_handler(e):
    return jsonify({
        'error': 'Rate limit exceeded',
        'message': str(e.description)
    }), 429

@app.errorhandler(500)
def internal_error(e):
    return jsonify({
        'error': 'Internal server error',
        'message': str(e)
    }), 500

# ============================================
# MAIN
# ============================================

if __name__ == '__main__':
    print('=' * 60)
    print('🚀 VPN & RDP Admin Panel API Server')
    print('=' * 60)
    print('✅ Real-time WebSocket support enabled')
    print('✅ Brute-force protection enabled')
    print('✅ Rate limiting enabled')
    print('✅ Session management enabled')
    print('=' * 60)
    print('📡 Starting server on 0.0.0.0:5000')
    print('=' * 60)
    
    # Start background tasks
    start_background_tasks()
    
    # Run server with SocketIO
    socketio.run(app, host='0.0.0.0', port=5000, debug=False, allow_unsafe_werkzeug=True)
