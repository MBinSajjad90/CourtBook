import 'dotenv/config';
import assert from 'assert';
import { db } from './db/pg';
import { createApp } from './server';

async function runLiveSupabaseSmokeTests() {
  const { server } = createApp();
  await new Promise<void>((resolve) => server.listen(0, resolve));
  const addr = server.address();
  const port = typeof addr === 'object' && addr ? addr.port : 4000;
  const base = `http://127.0.0.1:${port}`;

  const testOwnerPhone = `+92399${Date.now().toString().slice(-7)}`;

  try {
    // 1. Live Supabase Health Check
    const health = await fetch(`${base}/health`).then((r) => r.json());
    assert.strictEqual(health.status, 'ok');
    assert.strictEqual(health.database.connected, true);
    assert.strictEqual(health.database.mode, 'supabase-postgis');
    console.log(`✓ 1. Live Supabase PostGIS health passed (${health.database.tablesCount} tables)`);

    // 2. Owner Multi-Device Login (Device 1: Home + Device 2: Site Manager)
    await fetch(`${base}/api/v1/auth/request-otp`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ phone: testOwnerPhone }),
    });
    const dev1 = await fetch(`${base}/api/v1/auth/verify-otp`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        phone: testOwnerPhone,
        code: '123456',
        fullName: 'Live Test Owner',
        role: 'owner',
        deviceLabel: 'Owner Phone (Home)',
      }),
    }).then((r) => r.json());
    assert.ok(dev1.token);

    await fetch(`${base}/api/v1/auth/request-otp`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ phone: testOwnerPhone }),
    });
    const dev2 = await fetch(`${base}/api/v1/auth/verify-otp`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        phone: testOwnerPhone,
        code: '123456',
        deviceLabel: 'Manager Phone (Site)',
      }),
    }).then((r) => r.json());
    assert.ok(dev2.token);

    const sessions = await fetch(`${base}/api/v1/auth/sessions`, {
      headers: { Authorization: `Bearer ${dev1.token}` },
    }).then((r) => r.json());
    assert.strictEqual(sessions.count, 2);
    console.log('✓ 2. Live Supabase Multi-Device Owner+Manager login passed (2 active phones)');

    // 3. Mandatory Payout Account + OTP Verification
    await fetch(`${base}/api/v1/auth/payout/request-otp`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${dev1.token}` },
      body: JSON.stringify({
        payoutType: 'jazzcash',
        payoutAccountNo: '03001234567',
        payoutTitle: 'Live Test Owner',
      }),
    });
    const payoutVerify = await fetch(`${base}/api/v1/auth/payout/verify-otp`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${dev1.token}` },
      body: JSON.stringify({ code: '654321' }),
    }).then((r) => r.json());
    assert.strictEqual(payoutVerify.payoutOtpVerified, true);
    console.log('✓ 3. Live Payout Account OTP verification passed');

    // 4. Register Venue in Supabase (with PostGIS point, generator, bats/balls/tapes)
    const created = await fetch(`${base}/api/v1/owner/venues`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${dev1.token}` },
      body: JSON.stringify({
        name: 'Smoke Test Indoor Arena',
        ownerName: 'Live Test Owner',
        managerName: 'Bilal',
        contactPhone: testOwnerPhone,
        addressText: 'Gulshan-e-Ravi, Lahore',
        areaName: 'Gulshan-e-Ravi',
        city: 'Lahore',
        lat: 31.5546,
        lng: 74.2945,
        noOfCourts: 2,
        baseHourlyPkr: 2500,
        sportType: 'indoor_cricket',
        surfaceType: 'mat',
        hasFloodlights: true,
        hasUps: true,
        hasGenerator: true,
        generatorHourlyPkr: 500,
        sportSpecs: { bats: 4, balls: 6, tapes: 3 },
      }),
    }).then((r) => r.json());
    assert.ok(created.venue?.id);
    const venueId = created.venue.id;
    console.log(`✓ 4. Venue saved to Supabase PostGIS (id: ${venueId})`);

    // 5. Admin Approves Venue in Supabase
    await fetch(`${base}/api/v1/auth/request-otp`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ phone: '+923000000001' }),
    });
    const admin = await fetch(`${base}/api/v1/auth/verify-otp`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ phone: '+923000000001', code: '123456', deviceLabel: 'Admin Test' }),
    }).then((r) => r.json());

    const approved = await fetch(`${base}/api/v1/admin/venues/${venueId}/status`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${admin.token}` },
      body: JSON.stringify({ status: 'approved' }),
    }).then((r) => r.json());
    assert.strictEqual(approved.venue.status, 'approved');
    console.log('✓ 5. Web Admin live venue approval in Supabase passed');

    // 6. Real PostGIS ST_DWithin 2-3 km Search
    const nearby = await fetch(`${base}/api/v1/venues/nearby?lat=31.5540&lng=74.2940&radius_km=3`).then((r) =>
      r.json(),
    );
    const found = nearby.venues.find((v: { id: string }) => v.id === venueId);
    assert.ok(found, 'Expected newly approved venue in PostGIS 3km radius search');
    assert.strictEqual(found.notFar, true);
    assert.ok(found.freeSlotsToday >= 1);
    console.log(`✓ 6. Real PostGIS ST_DWithin search passed (${found.distanceKm} km, ${found.freeSlotsToday} free slots)`);

    // 7. Lead Tracking, Live Chat & Pay Fee
    const lead = await fetch(`${base}/api/v1/venues/${venueId}/lead`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ eventType: 'get_number' }),
    }).then((r) => r.json());
    assert.strictEqual(lead.logged, true);

    const chat = await fetch(`${base}/api/v1/chats/send`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${dev2.token}` },
      body: JSON.stringify({ venueId, body: 'Salam from live Supabase test!' }),
    }).then((r) => r.json());
    assert.ok(chat.message?.id);

    const fee = await fetch(`${base}/api/v1/fees`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${dev1.token}` },
      body: JSON.stringify({
        venueId,
        amountPkr: 2500,
        method: 'jazzcash',
        txnRef: 'TID-LIVE-TEST',
      }),
    }).then((r) => r.json());
    assert.strictEqual(fee.payment.status, 'submitted');
    console.log('✓ 7. Live Supabase Lead, Chat & Pay Fee persistence passed');

    console.log('\nALL LIVE SUPABASE POSTGRESQL + POSTGIS SMOKE TESTS PASSED!');
  } finally {
    // Clean up temporary test owner (cascades test venue, slots, leads, chats, fees)
    await db().query(`DELETE FROM chat_messages WHERE sender_id IN (SELECT id FROM users WHERE phone = $1)`, [testOwnerPhone]);
    await db().query(`DELETE FROM fee_payments WHERE player_id IN (SELECT id FROM users WHERE phone = $1)`, [testOwnerPhone]);
    await db().query(`DELETE FROM users WHERE phone = $1`, [testOwnerPhone]);
    server.close();
    await db().end();
  }
}

runLiveSupabaseSmokeTests().catch((err) => {
  console.error(err);
  process.exit(1);
});
