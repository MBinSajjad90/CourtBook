import 'dotenv/config';
import fs from 'fs';
import path from 'path';
import { pool } from './pg';

async function migrate() {
  if (!pool) {
    console.error('ERROR: DATABASE_URL is not set in backend/.env');
    process.exit(1);
  }
  const sqlPath = path.resolve(__dirname, '../../database/001_init_courtbook_postgis.sql');
  const sql = fs.readFileSync(sqlPath, 'utf-8');
  console.log('Running CourtBook 12-table PostGIS migration against Supabase...');
  await pool.query(sql);
  const check = await pool.query(
    `SELECT table_name FROM information_schema.tables WHERE table_schema = 'public' ORDER BY table_name`,
  );
  console.log('Migration complete! Tables in Supabase:');
  for (const row of check.rows) {
    console.log(`  ✓ ${row.table_name}`);
  }
  await pool.end();
}

migrate().catch((err) => {
  console.error('Migration failed:', err);
  process.exit(1);
});
