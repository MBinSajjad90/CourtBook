const state = {
  apiBase: 'http://localhost:4000/api/v1',
  token: localStorage.getItem('cb_admin_token') || '',
  view: 'dashboard',
  overview: {},
  venues: [],
  users: [],
  banners: [],
  fees: [],
  laws: [],
};

const $ = (id) => document.getElementById(id);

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
  $('loginMsg').textContent = '';
  try {
    const res = await api('/auth/request-otp', {
      method: 'POST',
      body: JSON.stringify({ phone: $('adminPhone').value.trim() }),
    });
    $('otpBox').classList.remove('hidden');
    if (res.devOtpHint) $('adminOtp').value = res.devOtpHint;
  } catch (err) {
    $('loginMsg').textContent = `Cannot reach backend (${err.message}). Start backend first: npm run dev`;
  }
};

$('verifyOtpBtn').onclick = async () => {
  $('loginMsg').textContent = '';
  try {
    const res = await api('/auth/verify-otp', {
      method: 'POST',
      body: JSON.stringify({
        phone: $('adminPhone').value.trim(),
        code: $('adminOtp').value.trim(),
        deviceLabel: 'Web Admin Panel',
      }),
    });
    if (res.user?.role !== 'admin') {
      $('loginMsg').textContent = 'This phone is not an Administrator account.';
      return;
    }
    state.token = res.token;
    localStorage.setItem('cb_admin_token', res.token);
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
    $('apiStatusPill').textContent = 'Live API Connected';
    renderView();
  } catch (err) {
    $('apiStatusPill').textContent = `Error: ${err.message}`;
  }
}

window.updateVenueStatus = async (id, status) => {
  await api(`/admin/venues/${id}/status`, { method: 'PATCH', body: JSON.stringify({ status }) });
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
  await loadAllData();
};

function badge(status) {
  const s = String(status || '').toLowerCase();
  if (['approved', 'verified', 'active', 'confirmed'].includes(s)) return `<span class="badge b-green">${status}</span>`;
  if (['pending', 'submitted'].includes(s)) return `<span class="badge b-amber">${status}</span>`;
  if (['suspended', 'rejected', 'disputed'].includes(s)) return `<span class="badge b-red">${status}</span>`;
  return `<span class="badge b-blue">${status}</span>`;
}

function renderView() {
  const area = $('contentArea');
  const titles = {
    dashboard: 'W02 · Live KPI Dashboard',
    approvals: 'W03 · Owner & Venue Approvals (Satellite GPS Check)',
    payouts: 'W04 · Owner Payout Account Verification',
    users: 'W05 · Users & Multi-Device Session Audit',
    reports: 'W06 · Reports & Chat Moderation',
    banners: 'W07 · Home Screen Banner Scheduler',
    fees: 'W08 · Pay Fee Transaction Ledger',
    laws: 'W09 · Offline Sports Laws CMS',
    metaAds: 'W10 · Meta Ads Queue (Post-MVP)',
  };
  $('viewTitle').textContent = titles[state.view] || 'CourtBook Admin';

  if (state.view === 'dashboard') {
    const o = state.overview;
    area.innerHTML = `
      <div class="kpi-grid">
        <div class="kpi"><div class="label">Total Users</div><div class="val">${o.totalUsers ?? 0}</div></div>
        <div class="kpi" style="border-left-color:var(--blue)"><div class="label">Live Approved Venues</div><div class="val">${o.liveVenues ?? 0}</div></div>
        <div class="kpi" style="border-left-color:var(--amber)"><div class="label">Pending Venues</div><div class="val">${o.pendingVenues ?? 0}</div></div>
        <div class="kpi" style="border-left-color:var(--red)"><div class="label">GPS Pin Mismatches</div><div class="val">${o.pinMismatchVenues ?? 0}</div></div>
        <div class="kpi" style="border-left-color:var(--purple)"><div class="label">Banner Rent Revenue</div><div class="val">Rs ${(o.bannerRevenuePkr ?? 0).toLocaleString()}</div></div>
        <div class="kpi"><div class="label">Pay Fee Transactions</div><div class="val">${o.totalFeeTransactions ?? 0}</div></div>
      </div>
      <div class="card">
        <h3>Recent Registered Courts</h3>
        <table>
          <thead><tr><th>Venue</th><th>Owner</th><th>Sport</th><th>Rate</th><th>GPS Pin Check</th><th>Status</th></tr></thead>
          <tbody>
            ${state.venues.map((v) => `
              <tr>
                <td><strong>${v.name}</strong><br/><span style="font-size:11px;color:var(--muted)">${v.areaName}, ${v.city}</span></td>
                <td>${v.ownerName}</td>
                <td>${v.sportType} (${v.surfaceType})</td>
                <td>Rs ${v.baseHourlyPkr}/hr</td>
                <td>${v.pinMismatchFlag ? '<span class="badge b-red">&gt;500m Mismatch</span>' : '<span class="badge b-green">Gate Verified</span>'}</td>
                <td>${badge(v.status)}</td>
              </tr>`).join('')}
          </tbody>
        </table>
      </div>`;
  } else if (state.view === 'approvals') {
    area.innerHTML = `
      <div class="card">
        <h3>All Venues &amp; Satellite Pin Verification</h3>
        <table>
          <thead><tr><th>Venue &amp; Specs</th><th>Owner / Manager</th><th>GPS Pin</th><th>Status</th><th>Actions</th></tr></thead>
          <tbody>
            ${state.venues.map((v) => `
              <tr>
                <td>
                  <strong>${v.name}</strong> (${v.noOfCourts} courts)<br/>
                  <span style="font-size:11.5px;color:var(--muted)">${v.sportType} • ${v.surfaceType} • ${v.hasGenerator ? `Gen +Rs ${v.generatorHourlyPkr || 0}/hr` : 'No Gen'}</span>
                </td>
                <td>${v.ownerName}<br/><span style="font-size:11.5px;color:var(--muted)">Mgr: ${v.managerName || '—'}</span></td>
                <td>
                  ${v.pinMismatchFlag ? '<span class="badge b-red">Mismatch</span>' : '<span class="badge b-green">OK</span>'}<br/>
                  <a href="https://maps.google.com/?q=${v.lat},${v.lng}" target="_blank" style="font-size:11.5px;">Open Satellite Map</a>
                </td>
                <td>${badge(v.status)}</td>
                <td style="display:flex;gap:6px;">
                  <button class="btn btn-primary" onclick="updateVenueStatus('${v.id}','approved')">Approve</button>
                  <button class="btn btn-danger" onclick="updateVenueStatus('${v.id}','suspended')">Suspend</button>
                </td>
              </tr>`).join('')}
          </tbody>
        </table>
      </div>`;
  } else if (state.view === 'payouts') {
    const owners = state.users.filter((u) => u.role === 'owner');
    area.innerHTML = `
      <div class="card">
        <h3>Mandatory Owner Payout Accounts (For 'Pay Fee' Button)</h3>
        <table>
          <thead><tr><th>Owner</th><th>Method</th><th>Account #</th><th>Title</th><th>OTP Verified</th><th>Admin Status</th><th>Actions</th></tr></thead>
          <tbody>
            ${owners.map((u) => `
              <tr>
                <td><strong>${u.fullName}</strong><br/><span style="font-size:11px;color:var(--muted)">${u.phone}</span></td>
                <td>${u.payoutType || '—'}</td>
                <td>${u.payoutAccountNo || 'Not set'}</td>
                <td>${u.payoutTitle || '—'}</td>
                <td>${u.payoutOtpVerified ? '<span class="badge b-green">Yes (OTP)</span>' : '<span class="badge b-red">No</span>'}</td>
                <td>${badge(u.payoutAdminStatus)}</td>
                <td style="display:flex;gap:6px;">
                  <button class="btn btn-primary" onclick="updatePayoutStatus('${u.id}','verified')">Verify</button>
                  <button class="btn btn-danger" onclick="updatePayoutStatus('${u.id}','rejected')">Reject</button>
                </td>
              </tr>`).join('')}
          </tbody>
        </table>
      </div>`;
  } else if (state.view === 'users') {
    area.innerHTML = `
      <div class="card">
        <h3>Users &amp; Multi-Device Active Sessions</h3>
        <table>
          <thead><tr><th>Name</th><th>Phone</th><th>Role</th><th>City</th><th>Active Mobile Devices</th></tr></thead>
          <tbody>
            ${state.users.map((u) => `
              <tr>
                <td><strong>${u.fullName}</strong></td>
                <td>${u.phone}</td>
                <td><span class="badge b-purple">${u.role}</span></td>
                <td>${u.city || '—'}</td>
                <td><strong>${u.activeDeviceCount ?? 0}</strong> phone(s)</td>
              </tr>`).join('')}
          </tbody>
        </table>
      </div>`;
  } else if (state.view === 'reports') {
    area.innerHTML = `
      <div class="card">
        <h3>Reports &amp; Chat Moderation Queue</h3>
        <p style="color:var(--muted); font-size:13.5px;">No active abuse reports. Flagged chats and fake venue listings appear here for instant warning or suspension.</p>
      </div>`;
  } else if (state.view === 'banners') {
    area.innerHTML = `
      <div class="card">
        <h3>Home Screen Main Banner Rent Requests (Optional Paid Promotion)</h3>
        <table>
          <thead><tr><th>Venue</th><th>City</th><th>Plan</th><th>Amount</th><th>Proof</th><th>Stats</th><th>Status</th><th>Action</th></tr></thead>
          <tbody>
            ${state.banners.map((b) => `
              <tr>
                <td><strong>${b.venueName}</strong></td>
                <td>${b.city}</td>
                <td>${b.planType}</td>
                <td>Rs ${b.amountPkr.toLocaleString()}</td>
                <td>${b.paymentProof || b.paymentMethod || '—'}</td>
                <td>${b.impressions} views / ${b.clicks} clicks</td>
                <td>${badge(b.status)}</td>
                <td style="display:flex;gap:6px;">
                  <button class="btn btn-primary" onclick="updateBannerStatus('${b.id}','active')">Activate</button>
                  <button class="btn btn-danger" onclick="updateBannerStatus('${b.id}','rejected')">Reject</button>
                </td>
              </tr>`).join('')}
          </tbody>
        </table>
      </div>`;
  } else if (state.view === 'fees') {
    area.innerHTML = `
      <div class="card">
        <h3>Pay Fee Ledger (Direct Player → Verified Owner Payments)</h3>
        <table>
          <thead><tr><th>TXN Ref</th><th>Venue ID</th><th>Method</th><th>Amount</th><th>Status</th><th>Time</th></tr></thead>
          <tbody>
            ${state.fees.length ? state.fees.map((f) => `
              <tr>
                <td><strong>${f.txnRef}</strong></td>
                <td>${f.venueId}</td>
                <td>${f.method}</td>
                <td>Rs ${f.amountPkr.toLocaleString()}</td>
                <td>${badge(f.status)}</td>
                <td>${new Date(f.createdAt).toLocaleString()}</td>
              </tr>`).join('') : '<tr><td colspan="6" style="color:var(--muted)">No Pay Fee transactions logged yet.</td></tr>'}
          </tbody>
        </table>
      </div>`;
  } else if (state.view === 'laws') {
    area.innerHTML = `
      <div class="card">
        <h3>Publish New Sport Law (Syncs to Flutter Offline Cache)</h3>
        <form onsubmit="publishLaw(event)">
          <div style="display:grid;grid-template-columns:1fr 1fr 1fr;gap:10px;">
            <div><label>Sport</label><select id="lawSport"><option value="indoor_cricket">Indoor Cricket</option><option value="cricket">Outdoor Cricket</option><option value="badminton">Badminton</option><option value="basketball">Basketball</option></select></div>
            <div><label>Section</label><input id="lawSection" placeholder="e.g. Dismissals" required /></div>
            <div><label>Rule Title</label><input id="lawTitle" placeholder="e.g. One-Hand Wall Catch" required /></div>
          </div>
          <label>English Summary</label>
          <textarea id="lawEn" rows="2" required></textarea>
          <label>Roman Urdu Summary</label>
          <textarea id="lawUr" rows="2"></textarea>
          <label>Search Keywords (comma-separated)</label>
          <input id="lawKeywords" placeholder="wall, catch, indoor" />
          <button class="btn btn-primary" type="submit">Publish Law to App</button>
        </form>
      </div>
      <div class="card">
        <h3>Published Offline Laws (${state.laws.length})</h3>
        <table>
          <thead><tr><th>Sport</th><th>Title</th><th>English</th><th>Roman Urdu</th></tr></thead>
          <tbody>
            ${state.laws.map((l) => `
              <tr>
                <td><span class="badge b-blue">${l.sportType}</span></td>
                <td><strong>${l.ruleTitle}</strong></td>
                <td>${l.summaryEn}</td>
                <td>${l.summaryUr || '—'}</td>
              </tr>`).join('')}
          </tbody>
        </table>
      </div>`;
  } else if (state.view === 'metaAds') {
    area.innerHTML = `
      <div class="card">
        <h3>Meta (Facebook / Instagram) Managed Ad Campaigns <span class="badge b-amber">POST-MVP PHASE 7</span></h3>
        <p style="color:var(--muted); font-size:13px; margin-bottom:14px;">
          Deferred until after MVP launch — allows court owners to request geo-targeted Meta ad campaigns managed by CourtBook.
        </p>
        <div class="kanban">
          <div class="k-col"><h4>Requested</h4><div class="k-card"><strong>Goal Hub</strong><br/>Rs 15,000 • 7 days</div></div>
          <div class="k-col"><h4>Designing</h4><div class="k-card"><strong>Night Nets</strong><br/>Rs 12,000 • 7 days</div></div>
          <div class="k-col"><h4>Live on Meta</h4><div class="k-card"><strong>Star Indoor</strong><br/>Rs 20,000 • 14 days</div></div>
          <div class="k-col"><h4>Completed</h4><div class="k-card"><strong>Shuttle Zone</strong><br/>Rs 15,000 • 7 days</div></div>
        </div>
      </div>`;
  }
}

if (state.token) {
  enterAdmin();
}
