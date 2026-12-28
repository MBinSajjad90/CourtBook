import assert from 'assert';
import { createApp } from './server';

async function runSmokeTests() {
  const { server } = createApp();
  await new Promise<void>((resolve) => server.listen(0, resolve));
  const addr = server.address();
  const port = typeof addr === 'object' && addr ? addr.port : 4000;
  const base = `http://127.0.0.1:${port}`;

  try {
    // 1. Health Check
    const health = await fetch(`${base}/health`).then((r) => r.json());
    assert.strictEqual(health.status, 'ok');
    console.log('✓ 1. Health check passed');

    // 2. Nearby 2-3 km GPS Search
    const nearby = await fetch(`${base}/api/v1/venues/nearby?lat=31.5540&lng=74.2940&radius_km=3`).then((r) => r.json());
    assert.ok(nearby.count >= 2, 'Expected seeded Lahore venues within 3 km');
    assert.strictEqual(nearby.venues[0].notFar, true);
    console.log(`✓ 2. Nearby 2-3 km GPS search passed (${nearby.count} venues found)`);

    // 3. Multi-Device Owner Login (Device 1: Owner Home + Device 2: Site Manager)
    await fetch(`${base}/api/v1/auth/request-otp`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ phone: '+923001234567' }),
    });
    const dev1 = await fetch(`${base}/api/v1/auth/verify-otp`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ phone: '+923001234567', code: '123456', deviceLabel: 'Owner Phone (Home)' }),
    }).then((r) => r.json());
    assert.ok(dev1.token);

    await fetch(`${base}/api/v1/auth/request-otp`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ phone: '+923001234567' }),
    });
    const dev2 = await fetch(`${base}/api/v1/auth/verify-otp`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ phone: '+923001234567', code: '123456', deviceLabel: 'Manager Phone (Site)' }),
    }).then((r) => r.json());
    assert.ok(dev2.token);

    // Verify BOTH devices stay active simultaneously
    const sessions = await fetch(`${base}/api/v1/auth/sessions`, {
      headers: { Authorization: `Bearer ${dev1.token}` },
    }).then((r) => r.json());
    assert.ok(sessions.count >= 2, 'Multiple mobile sessions should be active simultaneously');
    console.log(`✓ 3. Multi-Device Owner+Manager login passed (${sessions.count} active phones)`);

    // 4. 1-Tap Live Slot Toggle by Site Manager (Device 2)
    const toggle = await fetch(`${base}/api/v1/owner/slots/toggle`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${dev2.token}` },
      body: JSON.stringify({ slotId: 'sl-1', status: 'booked' }),
    }).then((r) => r.json());
    assert.strictEqual(toggle.slot.status, 'booked');
    console.log('✓ 4. 1-Tap Live Slot Toggle passed');

    // 5. Player Lead Logging + Pay Fee + In-App Chat
    const lead = await fetch(`${base}/api/v1/venues/v-star-indoor/lead`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ eventType: 'get_number' }),
    }).then((r) => r.json());
    assert.strictEqual(lead.logged, true);

    const fee = await fetch(`${base}/api/v1/fees`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${dev1.token}` },
      body: JSON.stringify({
        venueId: 'v-star-indoor',
        slotId: 'sl-3',
        amountPkr: 2500,
        method: 'jazzcash',
        txnRef: 'TID-998877',
      }),
    }).then((r) => r.json());
    assert.strictEqual(fee.payment.status, 'submitted');
    console.log('✓ 5. Lead Tracking & Pay Fee submission passed');

    // 6. Admin Overview KPI Check
    await fetch(`${base}/api/v1/auth/request-otp`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ phone: '+923000000001' }),
    });
    const admin = await fetch(`${base}/api/v1/auth/verify-otp`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ phone: '+923000000001', code: '123456', deviceLabel: 'Admin Web' }),
    }).then((r) => r.json());

    const overview = await fetch(`${base}/api/v1/admin/overview`, {
      headers: { Authorization: `Bearer ${admin.token}` },
    }).then((r) => r.json());
    assert.ok(overview.liveVenues >= 2);
    console.log('✓ 6. Web Admin Overview API passed');

    console.log('\nALL COURTBOOK PHASE 2 BACKEND SMOKE TESTS PASSED!');
  } finally {
    server.close();
  }
}

runSmokeTests().catch((err) => {
  console.error(err);
  process.exit(1);
});
