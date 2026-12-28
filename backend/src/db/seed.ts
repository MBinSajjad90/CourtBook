import 'dotenv/config';
import { pool } from './pg';

async function seed() {
  if (!pool) {
    console.error('DATABASE_URL is not configured in backend/.env');
    process.exit(1);
  }

  console.log('Seeding CourtBook live Supabase database...');

  // 1. Default Administrator Account (+923000000001)
  await pool.query(`
    INSERT INTO users (phone, full_name, role, city, payout_otp_verified, payout_admin_status)
    VALUES ('+923000000001', 'CourtBook Admin', 'admin', 'Lahore', true, 'verified')
    ON CONFLICT (phone) DO NOTHING;
  `);

  // 2. Seed initial Sports Laws (if empty)
  const { rows: lawCountRows } = await pool.query(`SELECT COUNT(*)::int AS c FROM sports_laws`);
  if ((lawCountRows[0]?.c ?? 0) === 0) {
    const laws = [
      [
        'indoor_cricket',
        'Dismissals',
        'Wall Catch (Indoor Cricket)',
        'A ball hitting the side or back net/wall on the full and caught before touching the floor is NOT out unless local indoor rules specify one-hand wall catch.',
        'Indoor mein ball agar seedha side ya back net/deewar pe lag ke pakri jaye to out NAHI hota, jab tak dono teams ne one-hand wall catch pehle agree na kiya ho.',
        ['wall', 'catch', 'indoor', 'net'],
      ],
      [
        'indoor_cricket',
        'Extras',
        'Wide Ball & No Ball (Tape-Ball)',
        'Any delivery passing outside the marked wide guideline or bouncing above shoulder height is called Wide or No Ball with 1 extra run plus a re-bowl.',
        'Wide line se bahar ya kandhay se upar bounce hone wali ball Wide/No-ball hoti hai — 1 extra run milta hai aur ball dobara karani parti hai.',
        ['wide', 'noball', 'tape', 'extras'],
      ],
      [
        'badminton',
        'Scoring',
        'BWF 21-Point Rally Scoring',
        'A match is best of 3 games to 21 points. Every rally scores a point. At 20-all, a side must lead by 2 points (capped at 30-29).',
        'Har game 21 points ka hota hai aur har rally pe point milta hai. 20-20 pe 2 points ki lead chahiye (max 30 points).',
        ['21', 'scoring', 'bwf', 'badminton'],
      ],
      [
        'badminton',
        'Service',
        'Service Fault Rules',
        'The shuttle must be hit below 1.15m waist height with the racket shaft pointing downward, diagonally into the opponent service box.',
        'Service kamar (1.15m) se neeche se aur diagonal box mein karni hoti hai; line touch hone pe service valid hoti hai.',
        ['service', 'fault', 'shuttle'],
      ],
      [
        'basketball',
        'Violations',
        'Double Dribble & Traveling',
        'Once you stop dribbling and hold the ball, you cannot dribble again. Taking more than 2 steps without dribbling is Traveling (turnover).',
        'Dribble rok kar ball pakarne ke baad dobara dribble karna Double Dribble foul hai. Bina dribble 2 se zyada qadam lena Traveling hai.',
        ['dribble', 'traveling', 'foul', 'basketball'],
      ],
      [
        'basketball',
        'Clock',
        '24-Second Shot Clock & 3x3 Rules',
        'Full-court teams have 24 seconds to attempt a shot touching the rim. In 3x3 half-court, the shot clock is 12 seconds and games go to 21 points.',
        'Full court mein 24 seconds mein shot lena zaroori hai. 3x3 half-court mein 12 seconds shot clock aur 21 points target hota hai.',
        ['24', 'shot', 'clock', '3x3'],
      ],
    ];

    for (const [sport, section, title, en, ur, kw] of laws) {
      await pool.query(
        `INSERT INTO sports_laws (sport_type, section_title, rule_title, summary_en, summary_ur, keywords)
         VALUES ($1, $2, $3, $4, $5, $6)`,
        [sport, section, title, en, ur, kw],
      );
    }
    console.log(`✓ Seeded ${laws.length} Sports Laws into Supabase`);
  }

  console.log('✓ Admin account (+923000000001) & Sports Laws ready in Supabase!');
  await pool.end();
}

seed().catch((err) => {
  console.error('Seed failed:', err);
  process.exit(1);
});
