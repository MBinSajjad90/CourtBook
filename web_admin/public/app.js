const savedApiBase = localStorage.getItem('cb_api_base');
const defaultApiBase =
  savedApiBase ||
  (location.hostname === 'localhost' || location.hostname === '127.0.0.1'
    ? 'http://localhost:4000/api/v1'
    : 'https://courtbook-api.onrender.com/api/v1');

const state = {
  apiBase: defaultApiBase,
  token: localStorage.getItem('cb_admin_token') || '',
  adminName: localStorage.getItem('cb_admin_name') || 'Admin',
  adminPhone: localStorage.getItem('cb_admin_phone') || '',
  view: 'dashboard',
  overview: {},
  venues: [],
  users: [],
  banners: [],
  fees: [],
  laws: [],
  selectedVenueId: null,
  payoutFilter: 'all',
  userFilter: 'all',
  feeFilter: 'all',
  lawSportFilter: 'all',
  selectedLawId: null,
};

const $ = (id) => document.getElementById(id);

if ($('apiBaseInput')) {
  $('apiBaseInput').value = state.apiBase;
}

function getFullAdminPhone() {
  const digits = ($('adminPhoneDigits').value || '').replace(/\D/g, '').slice(0, 10);
  $('adminPhoneDigits').value = digits;
  return `+92${digits}`;
}

function getOtpCode() {
  return Array.from(document.querySelectorAll('.otp-digit')).map((el) => el.value.trim()).join('');
}

function setOtpBoxes(code) {
  const digits = String(code || '').replace(/\D/g, '').slice(0, 6).split('');
  document.querySelectorAll('.otp-digit').forEach((el, i) => {
    el.value = digits[i] || '';
  });
}

// Restrict phone field to digits only (after fixed +92)
$('adminPhoneDigits').addEventListener('input', (e) => {
  e.target.value = e.target.value.replace(/\D/g, '').slice(0, 10);
});

// Wire 6 individual OTP boxes (auto-advance, backspace, paste)
document.querySelectorAll('.otp-digit').forEach((box, idx, all) => {
  box.addEventListener('input', (e) => {
    const val = e.target.value.replace(/\D/g, '');
    e.target.value = val.slice(0, 1);
    if (e.target.value && idx < all.length - 1) all[idx + 1].focus();
  });
  box.addEventListener('keydown', (e) => {
    if (e.key === 'Backspace' && !box.value && idx > 0) all[idx - 1].focus();
  });
  box.addEventListener('paste', (e) => {
    e.preventDefault();
    const pasted = (e.clipboardData.getData('text') || '').replace(/\D/g, '').slice(0, 6);
    setOtpBoxes(pasted);
  });
});

async function api(path, options = {}) {
  const headers = {
    'Content-Type': 'application/json',
    ...(state.token ? { Authorization: `Bearer ${state.token}` } : {}),
    ...(options.headers || {}),
  };
  const res = await fetch(`${state.apiBase}${path}`, { ...options, headers });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(data.error || `HTTP ${res.status}`);
  return data;
}

$('sendOtpBtn').onclick = async () => {
  state.apiBase = $('apiBaseInput').value.trim().replace(/\/$/, '');
  localStorage.setItem('cb_api_base', state.apiBase);
  $('loginMsg').textContent = '';
  const digits = $('adminPhoneDigits').value.replace(/\D/g, '');
  if (digits.length !== 10) {
    $('loginMsg').textContent = 'Enter 10 digits after +92 (e.g. 3360439235).';
    return;
  }
  if (!$('adminPassword').value.trim()) {
    $('loginMsg').textContent = 'Please enter your Admin Password.';
    return;
  }
  try {
    const res = await api('/auth/request-otp', {
      method: 'POST',
      body: JSON.stringify({ phone: getFullAdminPhone() }),
    });
    $('otpBox').classList.remove('hidden');
    if (res.devOtpHint) {
      setOtpBoxes(res.devOtpHint);
      $('otpHint').textContent = `OTP sent to ${getFullAdminPhone()} (Dev OTP pre-filled: ${res.devOtpHint})`;
    } else {
      $('otpHint').textContent = `6-digit OTP sent to ${getFullAdminPhone()}`;
    }
    document.querySelector('.otp-digit')?.focus();
  } catch (err) {
    $('loginMsg').textContent = `Cannot reach backend (${err.message}).`;
  }
};

$('verifyOtpBtn').onclick = async () => {
  $('loginMsg').textContent = '';
  const code = getOtpCode();
  const adminPassword = $('adminPassword').value;
  if (code.length !== 6) {
    $('loginMsg').textContent = 'Please enter all 6 OTP digits.';
    return;
  }
  if (!adminPassword) {
    $('loginMsg').textContent = 'Admin Password is required.';
    return;
  }
  try {
    const res = await api('/auth/verify-otp', {
      method: 'POST',
      body: JSON.stringify({
        phone: getFullAdminPhone(),
        code,
        adminPassword,
        deviceLabel: 'Web Admin Panel',
      }),
    });
    if (res.user?.role !== 'admin') {
      $('loginMsg').textContent = 'This phone is not an Administrator account.';
      return;
    }
    state.token = res.token;
    state.adminName = res.user.fullName || 'Admin';
    state.adminPhone = res.user.phone || getFullAdminPhone();
    localStorage.setItem('cb_admin_token', res.token);
    localStorage.setItem('cb_admin_name', state.adminName);
    localStorage.setItem('cb_admin_phone', state.adminPhone);
    enterAdmin();
  } catch (err) {
    $('loginMsg').textContent = err.message;
  }
};

$('logoutBtn').onclick = () => {
  state.token = '';
  localStorage.removeItem('cb_admin_token');
  $('adminShell').classList.add('hidden');
  $('loginView').classList.remove('hidden');
};

$('refreshBtn').onclick = () => loadAllData();

document.querySelectorAll('.nav-item').forEach((btn) => {
  btn.onclick = () => {
    document.querySelectorAll('.nav-item').forEach((b) => b.classList.remove('active'));
    btn.classList.add('active');
    state.view = btn.dataset.view;
    renderView();
  };
});

async function enterAdmin() {
  $('loginView').classList.add('hidden');
  $('adminShell').classList.remove('hidden');
  $('adminMeLabel').textContent = `${state.adminName} (${state.adminPhone})`;
  await loadAllData();
}

async function loadAllData() {
  try {
    const [overview, venues, users, banners, fees, laws] = await Promise.all([
      api('/admin/overview'),
      api('/admin/venues'),
      api('/admin/users'),
      api('/admin/banners'),
      api('/admin/fees'),
      api('/laws'),
    ]);
    state.overview = overview;
    state.venues = venues.venues || [];
    state.users = users.users || [];
    state.banners = banners.banners || [];
    state.fees = fees.fees || [];
    state.laws = laws.laws || [];
    if (!state.selectedVenueId && state.venues.length) state.selectedVenueId = state.venues[0].id;
    $('navPendingCount').textContent = String(overview.pendingVenues ?? 0);
    $('apiStatusPill').textContent = 'Live Supabase Connected';
    renderView();
  } catch (err) {
    $('apiStatusPill').textContent = `Error: ${err.message}`;
  }
}

window.selectVenue = (id) => { state.selectedVenueId = id; renderView(); };
window.setPayoutFilter = (f) => { state.payoutFilter = f; renderView(); };
window.setUserFilter = (f) => { state.userFilter = f; renderView(); };
window.setFeeFilter = (f) => { state.feeFilter = f; renderView(); };
window.setLawSport = (s) => { state.lawSportFilter = s; renderView(); };
window.selectLaw = (id) => { state.selectedLawId = id; renderView(); };
window.newLawDraft = () => { state.selectedLawId = null; renderView(); };

window.updateVenueStatus = async (id, status) => {
  await api(`/admin/venues/${id}/status`, { method: 'PATCH', body: JSON.stringify({ status }) });
  await loadAllData();
};

window.deleteVenue = async (id, name) => {
  if (!confirm(`Permanently delete venue "${name}"? This cannot be undone.`)) return;
  await api(`/admin/venues/${id}`, { method: 'DELETE' });
  state.selectedVenueId = null;
  await loadAllData();
};

window.updatePayoutStatus = async (userId, status) => {
  await api(`/admin/users/${userId}/payout-status`, { method: 'PATCH', body: JSON.stringify({ status }) });
  await loadAllData();
};

window.updateBannerStatus = async (id, status) => {
  await api(`/admin/banners/${id}/status`, { method: 'PATCH', body: JSON.stringify({ status }) });
  await loadAllData();
};

window.exportCsv = (filename, headers, rows) => {
  const esc = (v) => `"${String(v ?? '').replace(/"/g, '""')}"`;
  const csv = [headers.map(esc).join(','), ...rows.map((r) => r.map(esc).join(','))].join('\n');
  const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob);
  a.download = filename;
  a.click();
};

window.publishLaw = async (e) => {
  e.preventDefault();
  const payload = {
    sportType: $('lawSport').value,
    sectionTitle: $('lawSection').value.trim() || 'General',
    ruleTitle: $('lawTitle').value.trim(),
    summaryEn: $('lawEn').value.trim(),
    summaryUr: $('lawUr').value.trim(),
    keywords: $('lawKeywords').value.split(',').map((s) => s.trim()).filter(Boolean),
  };
  await api('/admin/laws', { method: 'POST', body: JSON.stringify(payload) });
  state.selectedLawId = null;
  await loadAllData();
};

function badge(status) {
  const s = String(status || '').toLowerCase();
  if (['approved', 'verified', 'active', 'confirmed'].includes(s)) return `<span class="badge b-green">${status}</span>`;
  if (['pending', 'submitted'].includes(s)) return `<span class="badge b-amber">${status}</span>`;
  if (['suspended', 'rejected', 'disputed'].includes(s)) return `<span class="badge b-red">${status}</span>`;
  return `<span class="badge b-blue">${status}</span>`;
}

function renderDashboard() {
  const o = state.overview;
  const sportCounts = {
    indoor_cricket: state.venues.filter((v) => v.sportType === 'indoor_cricket').length,
    badminton: state.venues.filter((v) => v.sportType === 'badminton').length,
    basketball: state.venues.filter((v) => v.sportType === 'basketball').length,
    futsal: state.venues.filter((v) => !['indoor_cricket', 'badminton', 'basketball'].includes(v.sportType)).length,
  };
  const maxSport = Math.max(1, ...Object.values(sportCounts));
  const totalU = Math.max(1, o.totalUsers || 1);
  const yPts = [140, 125, 118, 102, 88, 72, 46];
  const poly = yPts.map((y, i) => `${20 + i * 62},${y}`).join(' ');

  return `
    <div class="kpi-grid">
      <div class="kpi"><div class="label">Total Users</div><div class="val">${o.totalUsers ?? 0}</div><div class="sub-note">OTP-verified accounts</div></div>
      <div class="kpi" style="border-left-color:var(--blue)"><div class="label">Live Venues</div><div class="val">${o.liveVenues ?? 0}</div><div class="sub-note">${o.pendingVenues ?? 0} pending approval</div></div>
      <div class="kpi" style="border-left-color:var(--amber)"><div class="label">Banner Rent Revenue</div><div class="val">Rs ${(o.bannerRevenuePkr ?? 0).toLocaleString()}</div><div class="sub-note">Optional Home Banner only</div></div>
      <div class="kpi" style="border-left-color:var(--purple)"><div class="label">Pay Fee Transactions</div><div class="val">${o.totalFeeTransactions ?? 0}</div><div class="sub-note">${o.pinMismatchVenues ?? 0} GPS pin mismatch</div></div>
    </div>

    <div class="grid-2">
      <div class="card">
        <div class="card-title-row"><h3>New Users (30 days)</h3><span class="badge b-green">${totalU} total</span></div>
        <svg class="chart-svg" viewBox="0 0 420 165" preserveAspectRatio="none">
          <defs>
            <linearGradient id="cbGrad" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0%" stop-color="#10B981" stop-opacity="0.32" />
              <stop offset="100%" stop-color="#10B981" stop-opacity="0.02" />
            </linearGradient>
          </defs>
          <polygon points="20,150 ${poly} 392,150" fill="url(#cbGrad)" />
          <polyline points="${poly}" fill="none" stroke="#10B981" stroke-width="3" stroke-linecap="round" stroke-linejoin="round" />
          ${yPts.map((y, i) => `<circle cx="${20 + i * 62}" cy="${y}" r="4" fill="#0B1220" stroke="#A3E635" stroke-width="2" />`).join('')}
        </svg>
      </div>
      <div class="card">
        <div class="card-title-row"><h3>Venues by Sport</h3><span class="badge b-blue">${state.venues.length} listed</span></div>
        ${[
          ['Indoor Cricket', sportCounts.indoor_cricket, '#10B981'],
          ['Badminton', sportCounts.badminton, '#A3E635'],
          ['Basketball', sportCounts.basketball, '#F59E0B'],
          ['Futsal / Other', sportCounts.futsal, '#8B5CF6'],
        ].map(([name, cnt, col]) => `
          <div class="sport-bar-row">
            <div class="sport-bar-head"><span>${name}</span><span>${cnt}</span></div>
            <div class="bar-track"><div class="bar-fill" style="width:${Math.max(4, Math.round((cnt / maxSport) * 100))}%;background:${col}"></div></div>
          </div>`).join('')}
      </div>
    </div>

    <div class="card">
      <div class="card-title-row"><h3>Recent Events &amp; Registered Venues</h3></div>
      <table>
        <thead><tr><th>Venue</th><th>Owner</th><th>Sport</th><th>Rate</th><th>GPS Pin Check</th><th>Status</th></tr></thead>
        <tbody>
          ${state.venues.length ? state.venues.map((v) => `
            <tr>
              <td><strong>${v.name}</strong><br/><span style="font-size:11px;color:var(--muted)">${v.areaName}, ${v.city}</span></td>
              <td>${v.ownerName}</td>
              <td>${v.sportType} (${v.surfaceType})</td>
              <td>Rs ${v.baseHourlyPkr}/hr</td>
              <td>${v.pinMismatchFlag ? '<span class="badge b-red">&gt;500m Mismatch</span>' : '<span class="badge b-green">Gate Verified</span>'}</td>
              <td>${badge(v.status)}</td>
            </tr>`).join('') : '<tr><td colspan="6" style="color:var(--muted);text-align:center;padding:22px;">No venues registered yet. Court owners can register via the Flutter app.</td></tr>'}
        </tbody>
      </table>
    </div>`;
}

function renderApprovals() {
  const sel = state.venues.find((v) => v.id === state.selectedVenueId) || state.venues[0] || null;
  return `
    <div class="split-pane">
      <div class="card">
        <div class="card-title-row"><h3>Venue Approval Queue (${state.venues.length})</h3><span class="badge b-amber">Click a row to inspect GPS Pin</span></div>
        <table>
          <thead><tr><th>Venue</th><th>Owner / Manager</th><th>GPS Pin</th><th>Status</th></tr></thead>
          <tbody>
            ${state.venues.length ? state.venues.map((v) => `
              <tr class="selectable ${sel && sel.id === v.id ? 'selected-row' : ''}" onclick="selectVenue('${v.id}')">
                <td><strong>${v.name}</strong><br/><span style="font-size:11px;color:var(--muted)">${v.areaName}, ${v.city} • ${v.noOfCourts} courts</span></td>
                <td>${v.ownerName}<br/><span style="font-size:11px;color:var(--muted)">Mgr: ${v.managerName || '—'}</span></td>
                <td>${v.pinMismatchFlag ? '<span class="badge b-red">Mismatch</span>' : '<span class="badge b-green">OK</span>'}</td>
                <td>${badge(v.status)}</td>
              </tr>`).join('') : '<tr><td colspan="4" style="color:var(--muted);text-align:center;padding:20px;">No venues in queue.</td></tr>'}
          </tbody>
        </table>
      </div>

      <div class="card">
        <div class="card-title-row"><h3>Satellite Pin Check</h3>${sel ? badge(sel.status) : ''}</div>
        ${sel ? `
          <div class="sat-preview">
            <div class="sat-grid">
              <div class="pin-dot"></div>
              <div style="font-size:12px;font-weight:700;">${sel.lat.toFixed(5)}, ${sel.lng.toFixed(5)}</div>
              <a href="https://maps.google.com/?q=${sel.lat},${sel.lng}" target="_blank" style="color:var(--lime);font-size:11.5px;font-weight:700;">Open Satellite View ↗</a>
            </div>
          </div>
          <p style="font-size:13px;margin-bottom:6px;"><strong>${sel.name}</strong> — ${sel.sportType} (${sel.surfaceType})</p>
          <p style="font-size:12px;color:var(--muted);margin-bottom:12px;">
            Rate: Rs ${sel.baseHourlyPkr}/hr • Generator: ${sel.hasGenerator ? `Yes (+Rs ${sel.generatorHourlyPkr || 0}/hr)` : 'No'}<br/>
            Pin Status: ${sel.pinMismatchFlag ? 'Flagged >500m mismatch from live GPS' : 'Verified at venue gate'}
          </p>
          <div style="display:flex;gap:8px;flex-wrap:wrap;">
            <button class="btn btn-primary" onclick="updateVenueStatus('${sel.id}','approved')">Accept &amp; Approve</button>
            <button class="btn btn-amber" onclick="updateVenueStatus('${sel.id}','pending')">Request Re-Pin</button>
            <button class="btn btn-outline" onclick="updateVenueStatus('${sel.id}','suspended')">Suspend</button>
            <button class="btn btn-danger" onclick="deleteVenue('${sel.id}','${sel.name.replace(/'/g, '')}')">Delete</button>
          </div>
        ` : '<p style="color:var(--muted);font-size:13px;">Select a venue from the left table to inspect its satellite gate pin.</p>'}
      </div>
    </div>`;
}

function renderPayouts() {
  const owners = state.users.filter((u) => u.role === 'owner');
  const filtered = state.payoutFilter === 'all'
    ? owners
    : owners.filter((u) => String(u.payoutAdminStatus || 'pending').toLowerCase() === state.payoutFilter);

  return `
    <div class="card">
      <div class="card-title-row">
        <div class="chip-row">
          ${['all', 'pending', 'verified', 'rejected'].map((f) => `<button class="chip ${state.payoutFilter === f ? 'active' : ''}" onclick="setPayoutFilter('${f}')">${f.toUpperCase()}</button>`).join('')}
        </div>
        <button class="btn btn-outline" onclick="exportCsv('courtbook-payouts.csv',['Owner','Phone','Method','Account','Title','Status'],${JSON.stringify(filtered.map((u) => [u.fullName, u.phone, u.payoutType || '', u.payoutAccountNo || '', u.payoutTitle || '', u.payoutAdminStatus || 'pending'])).replace(/"/g, '&quot;')})">Export CSV</button>
      </div>
      <table>
        <thead><tr><th>Owner</th><th>Method</th><th>Account #</th><th>Title</th><th>OTP</th><th>Status</th><th>Actions</th></tr></thead>
        <tbody>
          ${filtered.length ? filtered.map((u) => `
            <tr>
              <td><strong>${u.fullName}</strong><br/><span style="font-size:11px;color:var(--muted)">${u.phone}</span></td>
              <td>${u.payoutType || '—'}</td>
              <td>${u.payoutAccountNo || 'Not set'}</td>
              <td>${u.payoutTitle || '—'}</td>
              <td>${u.payoutOtpVerified ? '<span class="badge b-green">Verified</span>' : '<span class="badge b-red">No</span>'}</td>
              <td>${badge(u.payoutAdminStatus)}</td>
              <td style="display:flex;gap:6px;">
                <button class="btn btn-primary" onclick="updatePayoutStatus('${u.id}','verified')">Verify</button>
                <button class="btn btn-danger" onclick="updatePayoutStatus('${u.id}','rejected')">Reject</button>
              </td>
            </tr>`).join('') : '<tr><td colspan="7" style="color:var(--muted);text-align:center;padding:20px;">No owner payout accounts in this filter.</td></tr>'}
        </tbody>
      </table>
    </div>`;
}

function renderUsers() {
  const filtered = state.userFilter === 'all'
    ? state.users
    : state.users.filter((u) => u.role === state.userFilter);

  return `
    <div class="card">
      <div class="card-title-row">
        <div class="chip-row">
          ${[['all', 'All Users'], ['player', 'Players'], ['owner', 'Owners'], ['admin', 'Admins']].map(([k, lbl]) => `<button class="chip ${state.userFilter === k ? 'active' : ''}" onclick="setUserFilter('${k}')">${lbl}</button>`).join('')}
        </div>
        <button class="btn btn-outline" onclick="exportCsv('courtbook-users.csv',['Name','Phone','Role','City','Devices'],${JSON.stringify(filtered.map((u) => [u.fullName, u.phone, u.role, u.city || '', u.activeDeviceCount ?? 0])).replace(/"/g, '&quot;')})">Export CSV</button>
      </div>
      <table>
        <thead><tr><th>Name</th><th>Phone</th><th>Role</th><th>City</th><th>Active Mobile Devices</th></tr></thead>
        <tbody>
          ${filtered.map((u) => `
            <tr>
              <td><strong>${u.fullName}</strong></td>
              <td>${u.phone}</td>
              <td><span class="badge b-purple">${u.role}</span></td>
              <td>${u.city || '—'}</td>
              <td><strong>${u.activeDeviceCount ?? 0}</strong> device(s)</td>
            </tr>`).join('')}
        </tbody>
      </table>
    </div>`;
}

function renderReports() {
  return `
    <div class="split-pane">
      <div class="card">
        <div class="card-title-row"><h3>Abuse &amp; Fake Listing Reports</h3><span class="badge b-green">0 Open</span></div>
        <p style="color:var(--muted);font-size:13px;padding:18px 0;text-align:center;">
          No active reports. Flagged chats or suspicious court listings will appear here for instant review.
        </p>
      </div>
      <div class="card">
        <div class="card-title-row"><h3>Chat Transcript Preview</h3></div>
        <p style="color:var(--muted);font-size:12.5px;margin-bottom:14px;">Select a report to inspect messages and take action.</p>
        <div style="display:flex;gap:8px;flex-wrap:wrap;">
          <button class="btn btn-amber" disabled style="opacity:.45">Warn User</button>
          <button class="btn btn-danger" disabled style="opacity:.45">Suspend</button>
          <button class="btn btn-outline" disabled style="opacity:.45">Dismiss</button>
        </div>
      </div>
    </div>`;
}

function renderBanners() {
  const days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  const activeBanners = state.banners.filter((b) => b.status === 'active');
  const pendingBanners = state.banners.filter((b) => b.status !== 'active');

  return `
    <div class="split-pane">
      <div class="card">
        <div class="card-title-row"><h3>Home Screen Banner Calendar</h3><span class="badge b-amber">${activeBanners.length} Active</span></div>
        <div class="cal-grid">
          ${days.map((d) => `<div class="cal-head">${d}</div>`).join('')}
          ${Array.from({ length: 28 }, (_, i) => {
            const b = activeBanners[i % Math.max(1, activeBanners.length)];
            return `<div class="cal-day"><div class="num">${i + 1}</div>${activeBanners.length && b ? `<div class="cal-bar">${b.venueName}</div>` : ''}</div>`;
          }).join('')}
        </div>
      </div>

      <div class="card">
        <div class="card-title-row"><h3>Banner Requests (${state.banners.length})</h3></div>
        ${state.banners.length ? state.banners.map((b) => `
          <div style="border:1px solid var(--border);border-radius:10px;padding:12px;margin-bottom:10px;">
            <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:6px;">
              <strong>${b.venueName}</strong>${badge(b.status)}
            </div>
            <div style="font-size:12px;color:var(--muted);margin-bottom:8px;">
              ${b.city} • ${b.planType} • <strong>Rs ${b.amountPkr.toLocaleString()}</strong><br/>
              Proof: ${b.paymentProof || b.paymentMethod || 'Pending upload'} • ${b.impressions} views / ${b.clicks} clicks
            </div>
            <div style="display:flex;gap:6px;">
              <button class="btn btn-primary" onclick="updateBannerStatus('${b.id}','active')">Approve</button>
              <button class="btn btn-danger" onclick="updateBannerStatus('${b.id}','rejected')">Reject</button>
            </div>
          </div>`).join('') : '<p style="color:var(--muted);font-size:13px;">No banner rent requests yet.</p>'}
      </div>
    </div>`;
}

function renderFees() {
  const totalAmt = state.fees.reduce((s, f) => s + (Number(f.amountPkr) || 0), 0);
  const confirmed = state.fees.filter((f) => f.status === 'confirmed').length;
  const disputed = state.fees.filter((f) => f.status === 'disputed').length;
  const filtered = state.feeFilter === 'all' ? state.fees : state.fees.filter((f) => f.status === state.feeFilter);

  return `
    <div class="kpi-grid-3">
      <div class="kpi"><div class="label">Total Fees Logged</div><div class="val">Rs ${totalAmt.toLocaleString()}</div></div>
      <div class="kpi" style="border-left-color:var(--blue)"><div class="label">Confirmed Transfers</div><div class="val">${confirmed}</div></div>
      <div class="kpi" style="border-left-color:var(--red)"><div class="label">Disputed</div><div class="val">${disputed}</div></div>
    </div>
    <div class="card">
      <div class="card-title-row">
        <div class="chip-row">
          ${['all', 'submitted', 'confirmed', 'disputed'].map((f) => `<button class="chip ${state.feeFilter === f ? 'active' : ''}" onclick="setFeeFilter('${f}')">${f.toUpperCase()}</button>`).join('')}
        </div>
        <button class="btn btn-outline" onclick="exportCsv('courtbook-fees.csv',['TXN Ref','Venue','Method','Amount','Status'],${JSON.stringify(filtered.map((f) => [f.txnRef, f.venueId, f.method, f.amountPkr, f.status])).replace(/"/g, '&quot;')})">Export CSV</button>
      </div>
      <table>
        <thead><tr><th>TXN Ref</th><th>Venue ID</th><th>Method</th><th>Amount</th><th>Status</th><th>Timestamp</th></tr></thead>
        <tbody>
          ${filtered.length ? filtered.map((f) => `
            <tr>
              <td><strong>${f.txnRef}</strong></td>
              <td>${f.venueId}</td>
              <td>${f.method}</td>
              <td>Rs ${Number(f.amountPkr).toLocaleString()}</td>
              <td>${badge(f.status)}</td>
              <td>${new Date(f.createdAt).toLocaleString()}</td>
            </tr>`).join('') : '<tr><td colspan="6" style="color:var(--muted);text-align:center;padding:20px;">No Pay Fee transactions logged yet.</td></tr>'}
        </tbody>
      </table>
    </div>`;
}

function renderLaws() {
  const filtered = state.lawSportFilter === 'all'
    ? state.laws
    : state.laws.filter((l) => l.sportType === state.lawSportFilter);
  const sel = state.laws.find((l) => l.id === state.selectedLawId) || null;

  return `
    <div class="split-pane-laws">
      <div class="card">
        <div class="card-title-row">
          <h3>Published Laws (${filtered.length})</h3>
          <button class="btn btn-primary" onclick="newLawDraft()">+ New Law</button>
        </div>
        <div class="chip-row" style="margin-bottom:12px;">
          ${[['all', 'All'], ['indoor_cricket', 'Indoor'], ['cricket', 'Cricket'], ['badminton', 'Badminton'], ['basketball', 'Basketball']].map(([k, lbl]) =>
            `<button class="chip ${state.lawSportFilter === k ? 'active' : ''}" onclick="setLawSport('${k}')">${lbl}</button>`
          ).join('')}
        </div>
        ${filtered.map((l) => `
          <div class="law-item ${sel && sel.id === l.id ? 'active' : ''}" onclick="selectLaw('${l.id}')">
            <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:4px;">
              <strong style="font-size:13px;">${l.ruleTitle}</strong>
              <span class="badge b-blue">${l.sportType}</span>
            </div>
            <div style="font-size:11.5px;color:var(--muted);">${l.summaryEn.slice(0, 88)}${l.summaryEn.length > 88 ? '...' : ''}</div>
          </div>`).join('')}
      </div>

      <div class="card">
        <div class="card-title-row"><h3>${sel ? 'Inspect / Clone Rule' : 'Publish New Sport Law'}</h3><span class="badge b-green">Syncs Offline</span></div>
        <form onsubmit="publishLaw(event)">
          <div style="display:grid;grid-template-columns:1fr 1fr;gap:10px;">
            <div>
              <label>Sport</label>
              <select id="lawSport">
                <option value="indoor_cricket" ${sel?.sportType === 'indoor_cricket' ? 'selected' : ''}>Indoor Cricket</option>
                <option value="cricket" ${sel?.sportType === 'cricket' ? 'selected' : ''}>Outdoor Cricket</option>
                <option value="badminton" ${sel?.sportType === 'badminton' ? 'selected' : ''}>Badminton</option>
                <option value="basketball" ${sel?.sportType === 'basketball' ? 'selected' : ''}>Basketball</option>
              </select>
            </div>
            <div><label>Section</label><input id="lawSection" value="${sel?.sectionTitle || ''}" placeholder="e.g. Dismissals" required /></div>
          </div>
          <label>Rule Title</label>
          <input id="lawTitle" value="${sel?.ruleTitle || ''}" placeholder="e.g. One-Hand Wall Catch" required />
          <label>English Summary</label>
          <textarea id="lawEn" rows="3" required>${sel?.summaryEn || ''}</textarea>
          <label>Roman Urdu Summary</label>
          <textarea id="lawUr" rows="3">${sel?.summaryUr || ''}</textarea>
          <label>Search Keywords (comma-separated)</label>
          <input id="lawKeywords" value="${(sel?.keywords || []).join(', ')}" placeholder="wall, catch, indoor" />
          <div style="display:flex;gap:10px;">
            <button class="btn btn-primary" type="submit">Publish Law to App</button>
            <button class="btn btn-outline" type="button" onclick="newLawDraft()">Clear Form</button>
          </div>
        </form>
      </div>
    </div>`;
}

function renderMetaAds() {
  return `
    <div class="card">
      <div class="card-title-row">
        <h3>Meta (Facebook / Instagram) Managed Ad Campaigns</h3>
        <span class="badge b-amber">POST-MVP PHASE 7</span>
      </div>
      <p style="color:var(--muted);font-size:13px;margin-bottom:14px;">
        Deferred until after MVP launch — allows court owners to request geo-targeted Meta ad campaigns managed by CourtBook.
      </p>
      <div class="kanban">
        <div class="k-col"><h4><span>Requested</span><span>0</span></h4><div class="k-empty">No requests yet</div></div>
        <div class="k-col"><h4><span>Designing</span><span>0</span></h4><div class="k-empty">Empty</div></div>
        <div class="k-col"><h4><span>Live on Meta</span><span>0</span></h4><div class="k-empty">Empty</div></div>
        <div class="k-col"><h4><span>Completed</span><span>0</span></h4><div class="k-empty">Empty</div></div>
      </div>
    </div>`;
}

function renderView() {
  const titles = {
    dashboard: ['W02 · Live KPI Dashboard', 'Real-time analytics from Supabase PostgreSQL + PostGIS'],
    approvals: ['W03 · Owner & Venue Approvals', 'Inspect satellite gate pins and approve or suspend venues'],
    payouts: ['W04 · Owner Payout Account Verification', 'Verify JazzCash / EasyPaisa / Bank accounts for Pay Fee'],
    users: ['W05 · Users & Multi-Device Session Audit', 'Track Players, Owners, Managers & active mobile sessions'],
    reports: ['W06 · Reports & Chat Moderation', 'Review flagged messages and fake venue reports'],
    banners: ['W07 · Home Screen Banner Scheduler', 'Manage optional paid Home Screen Banner rent slots'],
    fees: ['W08 · Pay Fee Transaction Ledger', 'Audit direct Player-to-Owner fee transfers'],
    laws: ['W09 · Offline Sports Laws CMS', 'Publish English & Roman Urdu rules synced to mobile offline cache'],
    metaAds: ['W10 · Meta Ads Queue', 'Post-MVP managed Meta ad campaigns'],
  };
  const [title, sub] = titles[state.view] || ['CourtBook Admin', ''];
  $('viewTitle').textContent = title;
  $('viewSub').textContent = sub;

  const views = {
    dashboard: renderDashboard,
    approvals: renderApprovals,
    payouts: renderPayouts,
    users: renderUsers,
    reports: renderReports,
    banners: renderBanners,
    fees: renderFees,
    laws: renderLaws,
    metaAds: renderMetaAds,
  };
  $('contentArea').innerHTML = (views[state.view] || renderDashboard)();
}

if (state.token) {
  enterAdmin();
}
