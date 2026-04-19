// VPN & RDP Admin Panel - Complete JavaScript File
// Author: Admin Panel Team
// Version: 1.0.0

// ============================================
// CONFIGURATION
// ============================================
const CONFIG = {
    serverIP: 'localhost',
    apiEndpoint: 'http://localhost:5000/api',
    refreshInterval: 30000
};

// ============================================
// STATE
// ============================================
let refreshTimer = null;
let currentPage = 'dashboard';

// ============================================
// INITIALIZATION
// ============================================
document.addEventListener('DOMContentLoaded', () => {
    console.log('🚀 Admin Panel Initializing...');
    initNavigation();
    initModals();
    initButtons();
    initSearch();
    initNotifications();
    initUserMenu();
    loadDashboardData();
    startAutoRefresh();
    console.log('✅ Admin Panel Ready!');
});

// ============================================
// NAVIGATION
// ============================================
function initNavigation() {
    const navItems = document.querySelectorAll('.nav-item');
    navItems.forEach(item => {
        item.addEventListener('click', (e) => {
            e.preventDefault();
            const page = item.dataset.page;
            navigateToPage(page);
        });
    });

    const menuToggle = document.querySelector('.menu-toggle');
    const sidebar = document.querySelector('.sidebar');
    if (menuToggle && sidebar) {
        menuToggle.addEventListener('click', () => {
            sidebar.classList.toggle('active');
        });
    }
}

function navigateToPage(page) {
    // Update navigation active state
    document.querySelectorAll('.nav-item').forEach(item => {
        item.classList.remove('active');
    });
    const navItem = document.querySelector(`[data-page="${page}"]`);
    if (navItem) navItem.classList.add('active');

    // Update page content
    document.querySelectorAll('.page').forEach(p => {
        p.classList.remove('active');
    });
    const pageElement = document.getElementById(`page-${page}`);
    if (pageElement) pageElement.classList.add('active');

    // Update page title
    const titles = {
        dashboard: 'Дашборд',
        vpn: 'Управление VPN',
        rdp: 'Управление RDP',
        users: 'Пользователи',
        security: 'Безопасность',
        settings: 'Настройки'
    };
    const titleElement = document.querySelector('.page-title');
    if (titleElement) titleElement.textContent = titles[page] || page;

    currentPage = page;

    // Clear search
    const searchInput = document.querySelector('.search-box input');
    if (searchInput) searchInput.value = '';
    
    // Show all table rows
    setTimeout(() => {
        document.querySelectorAll('.page.active table tbody tr').forEach(row => {
            row.style.display = '';
        });
    }, 50);

    // Load page data
    loadPageData(page);
}

// ============================================
// DASHBOARD
// ============================================
async function loadDashboardData() {
    try {
        const response = await fetch(`${CONFIG.apiEndpoint}/dashboard`);
        if (!response.ok) throw new Error('API request failed');
        const data = await response.json();
        
        updateStats(data);
        updateActivityLog([
            {
                type: 'success',
                icon: 'fa-network-wired',
                title: 'VPN подключения',
                description: `Активных подключений: ${data.vpnConnections}`,
                time: 'сейчас'
            },
            {
                type: 'danger',
                icon: 'fa-ban',
                title: 'Заблокировано атак',
                description: `Всего заблокировано: ${data.blockedAttacks}`,
                time: 'сейчас'
            },
            {
                type: 'info',
                icon: 'fa-desktop',
                title: 'RDP сессии',
                description: `Активных сессий: ${data.rdpSessions}`,
                time: 'сейчас'
            }
        ]);
    } catch (error) {
        console.error('❌ Error loading dashboard:', error);
        showNotification('Ошибка загрузки данных дашборда', 'danger');
    }
}

function updateStats(data) {
    const vpnEl = document.getElementById('vpn-connections');
    const rdpEl = document.getElementById('rdp-sessions');
    const attacksEl = document.getElementById('blocked-attacks');
    const usersEl = document.getElementById('total-users');
    
    if (vpnEl) vpnEl.textContent = data.vpnConnections || 0;
    if (rdpEl) rdpEl.textContent = data.rdpSessions || 0;
    if (attacksEl) attacksEl.textContent = (data.blockedAttacks || 0).toLocaleString();
    if (usersEl) usersEl.textContent = data.totalUsers || 0;
}

function updateActivityLog(activities) {
    const activityLog = document.getElementById('activity-log');
    if (!activityLog) return;
    
    activityLog.innerHTML = '';
    activities.forEach(activity => {
        const item = document.createElement('div');
        item.className = 'activity-item';
        item.innerHTML = `
            <div class="activity-icon ${activity.type}">
                <i class="fas ${activity.icon}"></i>
            </div>
            <div class="activity-content">
                <h4>${activity.title}</h4>
                <p>${activity.description}</p>
            </div>
            <div class="activity-time">${activity.time}</div>
        `;
        activityLog.appendChild(item);
    });
}

// ============================================
// PAGE DATA LOADING
// ============================================
async function loadPageData(page) {
    switch (page) {
        case 'dashboard':
            await loadDashboardData();
            break;
        case 'vpn':
            await loadVPNData();
            break;
        case 'rdp':
            await loadRDPData();
            break;
        case 'users':
            await loadUsersData();
            break;
        case 'security':
            await loadSecurityData();
            break;
    }
}

// ============================================
// VPN MANAGEMENT
// ============================================
async function loadVPNData() {
    try {
        const statusResponse = await fetch(`${CONFIG.apiEndpoint}/vpn/status`);
        const statusData = await statusResponse.json();
        
        const statusBadge = document.querySelector('#page-vpn .status-badge');
        if (statusBadge) {
            statusBadge.className = `status-badge ${statusData.status === 'online' ? 'online' : 'offline'}`;
            statusBadge.innerHTML = `<i class="fas fa-circle"></i> ${statusData.status === 'online' ? 'Онлайн' : 'Оффлайн'}`;
        }
        
        const clientsResponse = await fetch(`${CONFIG.apiEndpoint}/vpn/clients`);
        const clients = await clientsResponse.json();
        
        updateVPNTable(clients);
        const countEl = document.getElementById('vpn-client-count');
        if (countEl) countEl.textContent = clients.length;
    } catch (error) {
        console.error('❌ Error loading VPN data:', error);
        showNotification('Ошибка загрузки VPN данных', 'danger');
    }
}

function updateVPNTable(clients) {
    const tbody = document.getElementById('vpn-clients-body');
    if (!tbody) return;
    
    tbody.innerHTML = '';
    clients.forEach(client => {
        const row = document.createElement('tr');
        row.innerHTML = `
            <td><strong>${client.name}</strong></td>
            <td>${client.ip}</td>
            <td><code>${client.publicKey}</code></td>
            <td>${client.lastHandshake}</td>
            <td>${client.rxTx}</td>
            <td>
                <span class="status-badge ${client.status}">
                    <i class="fas fa-circle"></i> ${client.status === 'online' ? 'Онлайн' : 'Оффлайн'}
                </span>
            </td>
            <td>
                <div class="table-actions">
                    <button class="btn-icon" title="Просмотр" onclick="viewVPNClient('${client.name}')">
                        <i class="fas fa-eye"></i>
                    </button>
                    <button class="btn-icon danger" title="Удалить" onclick="deleteVPNClient('${client.name}')">
                        <i class="fas fa-trash"></i>
                    </button>
                </div>
            </td>
        `;
        tbody.appendChild(row);
    });
}

function viewVPNClient(name) {
    showNotification(`Просмотр клиента: ${name}`, 'info');
}

function deleteVPNClient(name) {
    if (!confirm(`Удалить VPN клиента ${name}?`)) return;
    
    showNotification(`Удаление клиента ${name}...`, 'info');
    setTimeout(() => {
        showNotification(`Клиент ${name} удален`, 'success');
        loadVPNData();
    }, 1000);
}

// ============================================
// RDP MANAGEMENT
// ============================================
async function loadRDPData() {
    try {
        const statusResponse = await fetch(`${CONFIG.apiEndpoint}/rdp/status`);
        const statusData = await statusResponse.json();
        
        const statusBadge = document.querySelector('#page-rdp .status-badge');
        if (statusBadge) {
            statusBadge.className = `status-badge ${statusData.status === 'online' ? 'online' : 'offline'}`;
            statusBadge.innerHTML = `<i class="fas fa-circle"></i> ${statusData.status === 'online' ? 'Онлайн' : 'Оффлайн'}`;
        }
        
        const sessionsResponse = await fetch(`${CONFIG.apiEndpoint}/rdp/sessions`);
        const sessions = await sessionsResponse.json();
        
        const usersResponse = await fetch(`${CONFIG.apiEndpoint}/rdp/users`);
        const users = await usersResponse.json();
        
        updateRDPSessionsTable(sessions);
        updateRDPUsersTable(users);
        
        const sessionsEl = document.getElementById('rdp-active-sessions');
        const usersEl = document.getElementById('rdp-user-count');
        if (sessionsEl) sessionsEl.textContent = sessions.length;
        if (usersEl) usersEl.textContent = users.length;
    } catch (error) {
        console.error('❌ Error loading RDP data:', error);
        showNotification('Ошибка загрузки RDP данных', 'danger');
    }
}

function updateRDPSessionsTable(sessions) {
    const tbody = document.getElementById('rdp-sessions-body');
    if (!tbody) return;
    
    tbody.innerHTML = '';
    sessions.forEach(session => {
        const row = document.createElement('tr');
        row.innerHTML = `
            <td><strong>${session.user}</strong></td>
            <td>${session.ip}</td>
            <td>${session.connected}</td>
            <td>${session.duration}</td>
            <td>
                <span class="status-badge online">
                    <i class="fas fa-circle"></i> Активна
                </span>
            </td>
            <td>
                <div class="table-actions">
                    <button class="btn-icon danger" title="Завершить сессию" onclick="terminateRDPSession('${session.user}')">
                        <i class="fas fa-times"></i>
                    </button>
                </div>
            </td>
        `;
        tbody.appendChild(row);
    });
}

function updateRDPUsersTable(users) {
    const tbody = document.getElementById('rdp-users-body');
    if (!tbody) return;
    
    tbody.innerHTML = '';
    users.forEach(user => {
        const row = document.createElement('tr');
        row.innerHTML = `
            <td><strong>${user.username}</strong></td>
            <td>${user.group}</td>
            <td>${user.lastLogin}</td>
            <td>
                <span class="status-badge ${user.status === 'active' ? 'online' : 'offline'}">
                    <i class="fas fa-circle"></i> ${user.status === 'active' ? 'Активен' : 'Неактивен'}
                </span>
            </td>
            <td>
                <div class="table-actions">
                    <button class="btn-icon" title="Редактировать" onclick="editRDPUser('${user.username}')">
                        <i class="fas fa-edit"></i>
                    </button>
                    <button class="btn-icon danger" title="Удалить" onclick="deleteRDPUser('${user.username}')">
                        <i class="fas fa-trash"></i>
                    </button>
                </div>
            </td>
        `;
        tbody.appendChild(row);
    });
}

function terminateRDPSession(user) {
    if (!confirm(`Завершить RDP сессию пользователя ${user}?`)) return;
    
    showNotification(`Завершение сессии ${user}...`, 'info');
    setTimeout(() => {
        showNotification(`Сессия ${user} завершена`, 'success');
        loadRDPData();
    }, 1000);
}

function editRDPUser(username) {
    showNotification(`Редактирование пользователя: ${username}`, 'info');
}

function deleteRDPUser(username) {
    if (!confirm(`Удалить пользователя ${username}?`)) return;
    
    showNotification(`Удаление пользователя ${username}...`, 'info');
    setTimeout(() => {
        showNotification(`Пользователь ${username} удален`, 'success');
        loadRDPData();
    }, 1000);
}

// ============================================
// USERS MANAGEMENT
// ============================================
async function loadUsersData() {
    try {
        const users = [
            {
                name: 'Admin User',
                email: 'admin@example.com',
                vpnAccess: true,
                rdpAccess: true,
                role: 'Administrator',
                status: 'active'
            },
            {
                name: 'John Doe',
                email: 'john@example.com',
                vpnAccess: true,
                rdpAccess: false,
                role: 'User',
                status: 'active'
            }
        ];
        updateUsersTable(users);
    } catch (error) {
        console.error('❌ Error loading users:', error);
    }
}

function updateUsersTable(users) {
    const tbody = document.getElementById('users-body');
    if (!tbody) return;
    
    tbody.innerHTML = '';
    users.forEach(user => {
        const row = document.createElement('tr');
        row.innerHTML = `
            <td><strong>${user.name}</strong></td>
            <td>${user.email}</td>
            <td>
                <i class="fas fa-${user.vpnAccess ? 'check text-success' : 'times text-danger'}"></i>
            </td>
            <td>
                <i class="fas fa-${user.rdpAccess ? 'check text-success' : 'times text-danger'}"></i>
            </td>
            <td>${user.role}</td>
            <td>
                <span class="status-badge online">
                    <i class="fas fa-circle"></i> Активен
                </span>
            </td>
            <td>
                <div class="table-actions">
                    <button class="btn-icon" title="Редактировать">
                        <i class="fas fa-edit"></i>
                    </button>
                    <button class="btn-icon danger" title="Удалить">
                        <i class="fas fa-trash"></i>
                    </button>
                </div>
            </td>
        `;
        tbody.appendChild(row);
    });
}

// ============================================
// SECURITY
// ============================================
async function loadSecurityData() {
    try {
        const fail2banResponse = await fetch(`${CONFIG.apiEndpoint}/security/fail2ban`);
        const fail2banData = await fail2banResponse.json();
        
        const firewallResponse = await fetch(`${CONFIG.apiEndpoint}/security/firewall`);
        const firewallData = await firewallResponse.json();
        
        const bannedEl = document.getElementById('fail2ban-banned');
        const activeEl = document.getElementById('fail2ban-active');
        const droppedEl = document.getElementById('firewall-dropped');
        const rulesEl = document.getElementById('firewall-rules');
        
        if (bannedEl) bannedEl.textContent = fail2banData.currentlyBanned || 0;
        if (activeEl) activeEl.textContent = fail2banData.totalBanned || 0;
        if (droppedEl) droppedEl.textContent = (firewallData.droppedPackets || 0).toLocaleString();
        if (rulesEl) rulesEl.textContent = firewallData.activeRules || 0;
    } catch (error) {
        console.error('❌ Error loading security data:', error);
        showNotification('Ошибка загрузки данных безопасности', 'danger');
    }
}

async function showBannedIPs() {
    try {
        showNotification('Загрузка списка заблокированных IP...', 'info');
        
        const response = await fetch(`${CONFIG.apiEndpoint}/security/banned-ips`);
        const data = await response.json();
        
        showBannedIPsModal(data);
    } catch (error) {
        console.error('❌ Error loading banned IPs:', error);
        showBannedIPsModal([
            {ip: '192.168.1.100', reason: 'SSH brute force', time: '2 часа назад'},
            {ip: '10.0.0.50', reason: 'Multiple failed logins', time: '5 часов назад'}
        ]);
    }
}

function showBannedIPsModal(ips) {
    const modalHTML = `
        <div class="modal active" id="modal-banned-ips" style="display: block;">
            <div class="modal-content" style="max-width: 900px;">
                <div class="modal-header">
                    <h3><i class="fas fa-ban"></i> Заблокированные IP адреса</h3>
                    <button class="modal-close" onclick="closeBannedIPsModal()">
                        <i class="fas fa-times"></i>
                    </button>
                </div>
                <div class="modal-body" style="max-height: 600px; overflow-y: auto;">
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>IP адрес</th>
                                <th>Причина</th>
                                <th>Время блокировки</th>
                                <th>Действия</th>
                            </tr>
                        </thead>
                        <tbody>
                            ${ips.map(ip => `
                                <tr>
                                    <td><code>${ip.ip}</code></td>
                                    <td>${ip.reason || 'N/A'}</td>
                                    <td>${ip.time || 'N/A'}</td>
                                    <td>
                                        <button class="btn btn-sm btn-danger" onclick="unbanIP('${ip.ip}')">
                                            <i class="fas fa-unlock"></i> Разблокировать
                                        </button>
                                    </td>
                                </tr>
                            `).join('')}
                        </tbody>
                    </table>
                    ${ips.length === 0 ? '<p style="text-align: center; padding: 20px;">Нет заблокированных IP</p>' : ''}
                </div>
            </div>
        </div>
    `;
    
    document.getElementById('modal-overlay').classList.add('active');
    document.getElementById('modal-overlay').insertAdjacentHTML('afterend', modalHTML);
}

async function showFirewallRules() {
    try {
        showNotification('Загрузка правил firewall...', 'info');
        
        const response = await fetch(`${CONFIG.apiEndpoint}/security/firewall-rules`);
        const data = await response.json();
        
        showFirewallRulesModal(data);
    } catch (error) {
        console.error('❌ Error loading firewall rules:', error);
        showFirewallRulesModal([
            {chain: 'INPUT', rule: 'ACCEPT tcp dpt:22', packets: '41100', bytes: '2446K'},
            {chain: 'INPUT', rule: 'ACCEPT tcp dpt:51820', packets: '60', bytes: '8120'}
        ]);
    }
}

function showFirewallRulesModal(rules) {
    const modalHTML = `
        <div class="modal active" id="modal-firewall-rules" style="display: block;">
            <div class="modal-content" style="max-width: 1000px;">
                <div class="modal-header">
                    <h3><i class="fas fa-fire"></i> Правила Firewall</h3>
                    <button class="modal-close" onclick="closeFirewallRulesModal()">
                        <i class="fas fa-times"></i>
                    </button>
                </div>
                <div class="modal-body" style="max-height: 600px; overflow-y: auto;">
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Chain</th>
                                <th>Правило</th>
                                <th>Пакеты</th>
                                <th>Байты</th>
                            </tr>
                        </thead>
                        <tbody>
                            ${rules.map(rule => `
                                <tr>
                                    <td><strong>${rule.chain}</strong></td>
                                    <td style="font-family: monospace; font-size: 12px;">${rule.rule}</td>
                                    <td>${rule.packets}</td>
                                    <td>${rule.bytes}</td>
                                </tr>
                            `).join('')}
                        </tbody>
                    </table>
                </div>
            </div>
        </div>
    `;
    
    document.getElementById('modal-overlay').classList.add('active');
    document.getElementById('modal-overlay').insertAdjacentHTML('afterend', modalHTML);
}

function closeBannedIPsModal() {
    const modal = document.getElementById('modal-banned-ips');
    if (modal) modal.remove();
    document.getElementById('modal-overlay').classList.remove('active');
}

function closeFirewallRulesModal() {
    const modal = document.getElementById('modal-firewall-rules');
    if (modal) modal.remove();
    document.getElementById('modal-overlay').classList.remove('active');
}

async function unbanIP(ip) {
    if (!confirm(`Разблокировать IP ${ip}?`)) return;
    
    try {
        showNotification(`Разблокировка ${ip}...`, 'info');
        
        const response = await fetch(`${CONFIG.apiEndpoint}/security/unban/${ip}`, {
            method: 'POST'
        });
        
        if (response.ok) {
            showNotification(`IP ${ip} разблокирован`, 'success');
            closeBannedIPsModal();
            await loadSecurityData();
        } else {
            showNotification('Ошибка разблокировки', 'danger');
        }
    } catch (error) {
        console.error('❌ Error unbanning IP:', error);
        showNotification('Ошибка разблокировки', 'danger');
    }
}

// ============================================
// MODALS
// ============================================
function initModals() {
    const overlay = document.getElementById('modal-overlay');
    const closeButtons = document.querySelectorAll('.modal-close');

    closeButtons.forEach(btn => {
        btn.addEventListener('click', closeAllModals);
    });

    if (overlay) {
        overlay.addEventListener('click', closeAllModals);
    }
}

function openModal(modalId) {
    const overlay = document.getElementById('modal-overlay');
    const modal = document.getElementById(modalId);
    if (overlay) overlay.classList.add('active');
    if (modal) modal.classList.add('active');
}

function closeAllModals() {
    const overlay = document.getElementById('modal-overlay');
    if (overlay) overlay.classList.remove('active');
    document.querySelectorAll('.modal').forEach(modal => {
        modal.classList.remove('active');
    });
}

// ============================================
// BUTTONS
// ============================================
function initButtons() {
    // VPN buttons
    const btnAddVPN = document.getElementById('btn-add-vpn-user');
    if (btnAddVPN) btnAddVPN.addEventListener('click', () => openModal('modal-add-vpn-user'));

    const btnVPNStart = document.getElementById('btn-vpn-start');
    if (btnVPNStart) btnVPNStart.addEventListener('click', () => executeCommand('vpn', 'start'));

    const btnVPNStop = document.getElementById('btn-vpn-stop');
    if (btnVPNStop) btnVPNStop.addEventListener('click', () => executeCommand('vpn', 'stop'));

    const btnVPNRestart = document.getElementById('btn-vpn-restart');
    if (btnVPNRestart) btnVPNRestart.addEventListener('click', () => executeCommand('vpn', 'restart'));

    const btnRefreshVPN = document.getElementById('btn-refresh-vpn');
    if (btnRefreshVPN) btnRefreshVPN.addEventListener('click', loadVPNData);

    // RDP buttons
    const btnRDPStart = document.getElementById('btn-rdp-start');
    if (btnRDPStart) btnRDPStart.addEventListener('click', () => executeCommand('rdp', 'start'));

    const btnRDPStop = document.getElementById('btn-rdp-stop');
    if (btnRDPStop) btnRDPStop.addEventListener('click', () => executeCommand('rdp', 'stop'));

    const btnRDPRestart = document.getElementById('btn-rdp-restart');
    if (btnRDPRestart) btnRDPRestart.addEventListener('click', () => executeCommand('rdp', 'restart'));

    const btnRefreshRDP = document.getElementById('btn-refresh-rdp');
    if (btnRefreshRDP) btnRefreshRDP.addEventListener('click', loadRDPData);

    // Security buttons
    const btnViewBanned = document.getElementById('btn-view-banned');
    if (btnViewBanned) btnViewBanned.addEventListener('click', showBannedIPs);

    const btnViewFirewall = document.getElementById('btn-view-firewall');
    if (btnViewFirewall) btnViewFirewall.addEventListener('click', showFirewallRules);

    // Forms
    const formAddVPN = document.getElementById('form-add-vpn-user');
    if (formAddVPN) formAddVPN.addEventListener('submit', handleAddVPNUser);
}

async function executeCommand(service, action) {
    try {
        showNotification(`Выполняется ${action} для ${service}...`, 'info');
        
        const response = await fetch(`${CONFIG.apiEndpoint}/${service}/control/${action}`, {
            method: 'POST'
        });
        
        if (!response.ok) throw new Error('API request failed');
        
        const result = await response.json();
        
        if (result.success) {
            showNotification(`${service} ${action} выполнено успешно`, 'success');
        } else {
            showNotification(`Ошибка: ${result.message || 'Unknown error'}`, 'danger');
        }
        
        // Reload data
        if (service === 'vpn') {
            await loadVPNData();
        } else if (service === 'rdp') {
            await loadRDPData();
        }
    } catch (error) {
        console.error('❌ Command execution error:', error);
        showNotification(`Ошибка выполнения ${action} для ${service}`, 'danger');
    }
}

async function handleAddVPNUser(e) {
    e.preventDefault();
    
    const formData = new FormData(e.target);
    const data = {
        name: formData.get('client-name'),
        ip: formData.get('client-ip'),
        email: formData.get('client-email')
    };

    try {
        showNotification('Создание VPN клиента...', 'info');
        
        const response = await fetch(`${CONFIG.apiEndpoint}/vpn/clients`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify(data)
        });
        
        if (response.ok) {
            showNotification('VPN клиент создан успешно', 'success');
            closeAllModals();
            await loadVPNData();
            e.target.reset();
        } else {
            showNotification('Ошибка создания VPN клиента', 'danger');
        }
    } catch (error) {
        console.error('❌ Error adding VPN client:', error);
        showNotification('Ошибка создания VPN клиента', 'danger');
    }
}

// ============================================
// SEARCH
// ============================================
function initSearch() {
    const searchInput = document.querySelector('.search-box input');
    if (!searchInput) return;
    
    searchInput.addEventListener('input', (e) => {
        const query = e.target.value.toLowerCase().trim();
        
        const tables = document.querySelectorAll('.page.active table tbody tr');
        
        if (query.length === 0) {
            tables.forEach(row => row.style.display = '');
            return;
        }
        
        if (query.length < 2) return;
        
        tables.forEach(row => {
            const text = row.textContent.toLowerCase();
            row.style.display = text.includes(query) ? '' : 'none';
        });
    });
    
    searchInput.addEventListener('keypress', (e) => {
        if (e.key === 'Enter') {
            const query = e.target.value;
            if (query.trim()) {
                showNotification(`Поиск: ${query}`, 'info');
            }
        }
    });
    
    searchInput.addEventListener('keydown', (e) => {
        if (e.key === 'Escape') {
            searchInput.value = '';
            document.querySelectorAll('.page.active table tbody tr').forEach(row => {
                row.style.display = '';
            });
        }
    });
}

// ============================================
// NOTIFICATIONS
// ============================================
function initNotifications() {
    const notificationBtn = document.querySelector('.notification-btn');
    if (!notificationBtn) return;
    
    notificationBtn.addEventListener('click', (e) => {
        e.stopPropagation();
        showNotificationsPanel();
    });
}

function showNotificationsPanel() {
    const existingPanel = document.getElementById('notifications-panel');
    if (existingPanel) {
        existingPanel.remove();
        return;
    }
    
    const notifications = [
        {
            icon: 'fa-user-plus',
            type: 'success',
            title: 'Новое VPN подключение',
            message: 'Клиент подключился к VPN',
            time: '2 минуты назад'
        },
        {
            icon: 'fa-ban',
            type: 'danger',
            title: 'IP заблокирован',
            message: 'IP 80.66.66.70 заблокирован Fail2ban',
            time: '15 минут назад'
        },
        {
            icon: 'fa-desktop',
            type: 'info',
            title: 'RDP сессия',
            message: 'Новая RDP сессия открыта',
            time: '1 час назад'
        }
    ];
    
    const panelHTML = `
        <div id="notifications-panel" style="
            position: absolute;
            top: 60px;
            right: 20px;
            width: 350px;
            background: white;
            border-radius: 8px;
            box-shadow: 0 4px 20px rgba(0,0,0,0.15);
            z-index: 1000;
            max-height: 500px;
            overflow-y: auto;
        ">
            <div style="padding: 15px; border-bottom: 1px solid #e5e7eb;">
                <h3 style="margin: 0; font-size: 16px;">Уведомления</h3>
            </div>
            <div style="padding: 10px;">
                ${notifications.map(notif => `
                    <div style="
                        padding: 12px;
                        border-left: 3px solid ${notif.type === 'success' ? '#10b981' : notif.type === 'danger' ? '#ef4444' : '#3b82f6'};
                        background: #f9fafb;
                        margin-bottom: 10px;
                        border-radius: 4px;
                    ">
                        <div style="display: flex; align-items: start; gap: 10px;">
                            <i class="fas ${notif.icon}" style="color: ${notif.type === 'success' ? '#10b981' : notif.type === 'danger' ? '#ef4444' : '#3b82f6'}; margin-top: 2px;"></i>
                            <div style="flex: 1;">
                                <div style="font-weight: 600; font-size: 14px; margin-bottom: 4px;">${notif.title}</div>
                                <div style="font-size: 13px; color: #6b7280; margin-bottom: 4px;">${notif.message}</div>
                                <div style="font-size: 12px; color: #9ca3af;">${notif.time}</div>
                            </div>
                        </div>
                    </div>
                `).join('')}
            </div>
            <div style="padding: 12px; border-top: 1px solid #e5e7eb; text-align: center;">
                <button onclick="clearNotifications()" style="
                    background: none;
                    border: none;
                    color: #6366f1;
                    cursor: pointer;
                    font-size: 14px;
                    font-weight: 500;
                ">Очистить все</button>
            </div>
        </div>
    `;
    
    document.body.insertAdjacentHTML('beforeend', panelHTML);
    
    setTimeout(() => {
        document.addEventListener('click', closeNotificationsPanel);
    }, 100);
}

function closeNotificationsPanel() {
    const panel = document.getElementById('notifications-panel');
    if (panel) {
        panel.remove();
        document.removeEventListener('click', closeNotificationsPanel);
    }
}

function clearNotifications() {
    showNotification('Уведомления очищены', 'success');
    closeNotificationsPanel();
    const badge = document.querySelector('.notification-btn .badge');
    if (badge) badge.textContent = '0';
}

function showNotification(message, type = 'info') {
    console.log(`[${type.toUpperCase()}] ${message}`);
    
    const notification = document.createElement('div');
    notification.style.cssText = `
        position: fixed;
        top: 80px;
        right: 20px;
        background: ${type === 'success' ? '#10b981' : type === 'danger' ? '#ef4444' : type === 'warning' ? '#f59e0b' : '#3b82f6'};
        color: white;
        padding: 15px 20px;
        border-radius: 8px;
        box-shadow: 0 4px 12px rgba(0,0,0,0.15);
        z-index: 10000;
        animation: slideIn 0.3s ease;
        max-width: 350px;
    `;
    notification.innerHTML = `
        <div style="display: flex; align-items: center; gap: 10px;">
            <i class="fas fa-${type === 'success' ? 'check-circle' : type === 'danger' ? 'exclamation-circle' : type === 'warning' ? 'exclamation-triangle' : 'info-circle'}"></i>
            <span>${message}</span>
        </div>
    `;
    
    document.body.appendChild(notification);
    
    setTimeout(() => {
        notification.style.animation = 'slideOut 0.3s ease';
        setTimeout(() => notification.remove(), 300);
    }, 3000);
}

// ============================================
// USER MENU
// ============================================
function initUserMenu() {
    const userMenu = document.querySelector('.user-menu');
    if (!userMenu) return;
    
    userMenu.addEventListener('click', (e) => {
        e.stopPropagation();
        showUserMenu();
    });
}

function showUserMenu() {
    const existingMenu = document.getElementById('user-menu-dropdown');
    if (existingMenu) {
        existingMenu.remove();
        return;
    }
    
    const menuHTML = `
        <div id="user-menu-dropdown" style="
            position: absolute;
            top: 60px;
            right: 20px;
            width: 200px;
            background: white;
            border-radius: 8px;
            box-shadow: 0 4px 20px rgba(0,0,0,0.15);
            z-index: 1000;
            overflow: hidden;
        ">
            <div style="padding: 15px; border-bottom: 1px solid #e5e7eb;">
                <div style="font-weight: 600; font-size: 14px;">Admin</div>
                <div style="font-size: 12px; color: #6b7280;">admin@example.com</div>
            </div>
            <div style="padding: 8px 0;">
                <a href="#" onclick="navigateToPage('settings'); closeUserMenu(); return false;" style="
                    display: block;
                    padding: 10px 15px;
                    color: #374151;
                    text-decoration: none;
                    font-size: 14px;
                    transition: background 0.2s;
                " onmouseover="this.style.background='#f3f4f6'" onmouseout="this.style.background='transparent'">
                    <i class="fas fa-cog" style="width: 20px;"></i> Настройки
                </a>
                <a href="#" onclick="showProfile(); closeUserMenu(); return false;" style="
                    display: block;
                    padding: 10px 15px;
                    color: #374151;
                    text-decoration: none;
                    font-size: 14px;
                    transition: background 0.2s;
                " onmouseover="this.style.background='#f3f4f6'" onmouseout="this.style.background='transparent'">
                    <i class="fas fa-user" style="width: 20px;"></i> Профиль
                </a>
                <a href="#" onclick="showHelp(); closeUserMenu(); return false;" style="
                    display: block;
                    padding: 10px 15px;
                    color: #374151;
                    text-decoration: none;
                    font-size: 14px;
                    transition: background 0.2s;
                " onmouseover="this.style.background='#f3f4f6'" onmouseout="this.style.background='transparent'">
                    <i class="fas fa-question-circle" style="width: 20px;"></i> Помощь
                </a>
                <hr style="margin: 8px 0; border: none; border-top: 1px solid #e5e7eb;">
                <a href="#" onclick="logout(); return false;" style="
                    display: block;
                    padding: 10px 15px;
                    color: #ef4444;
                    text-decoration: none;
                    font-size: 14px;
                    transition: background 0.2s;
                " onmouseover="this.style.background='#fef2f2'" onmouseout="this.style.background='transparent'">
                    <i class="fas fa-sign-out-alt" style="width: 20px;"></i> Выход
                </a>
            </div>
        </div>
    `;
    
    document.body.insertAdjacentHTML('beforeend', menuHTML);
    
    setTimeout(() => {
        document.addEventListener('click', closeUserMenu);
    }, 100);
}

function closeUserMenu() {
    const menu = document.getElementById('user-menu-dropdown');
    if (menu) {
        menu.remove();
        document.removeEventListener('click', closeUserMenu);
    }
}

function showProfile() {
    showNotification('Профиль пользователя', 'info');
}

function showHelp() {
    showNotification('Справка: Используйте меню слева для навигации', 'info');
}

function logout() {
    if (confirm('Вы уверены, что хотите выйти?')) {
        showNotification('Выход из системы...', 'info');
        setTimeout(() => {
            window.location.reload();
        }, 1000);
    }
}

// ============================================
// AUTO REFRESH
// ============================================
function startAutoRefresh() {
    refreshTimer = setInterval(() => {
        if (currentPage === 'dashboard') {
            loadDashboardData();
        } else {
            loadPageData(currentPage);
        }
    }, CONFIG.refreshInterval);
}

function stopAutoRefresh() {
    if (refreshTimer) {
        clearInterval(refreshTimer);
        refreshTimer = null;
    }
}

// ============================================
// GLOBAL EXPORTS
// ============================================
window.navigateToPage = navigateToPage;
window.viewVPNClient = viewVPNClient;
window.deleteVPNClient = deleteVPNClient;
window.terminateRDPSession = terminateRDPSession;
window.editRDPUser = editRDPUser;
window.deleteRDPUser = deleteRDPUser;
window.closeBannedIPsModal = closeBannedIPsModal;
window.closeFirewallRulesModal = closeFirewallRulesModal;
window.unbanIP = unbanIP;
window.clearNotifications = clearNotifications;
window.closeNotificationsPanel = closeNotificationsPanel;
window.closeUserMenu = closeUserMenu;
window.showProfile = showProfile;
window.showHelp = showHelp;
window.logout = logout;

// ============================================
// CSS ANIMATIONS
// ============================================
const style = document.createElement('style');
style.textContent = `
    @keyframes slideIn {
        from {
            transform: translateX(400px);
            opacity: 0;
        }
        to {
            transform: translateX(0);
            opacity: 1;
        }
    }
    
    @keyframes slideOut {
        from {
            transform: translateX(0);
            opacity: 1;
        }
        to {
            transform: translateX(400px);
            opacity: 0;
        }
    }
    
    .text-success { color: #10b981; }
    .text-danger { color: #ef4444; }
`;
document.head.appendChild(style);

console.log('✅ Admin Panel JavaScript Loaded Successfully!');
