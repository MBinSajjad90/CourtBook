import { Pool } from 'pg';

const connectionString = process.env.DATABASE_URL?.trim();

export const pool: Pool | null = connectionString
  ? new Pool({
      connectionString,
      ssl: connectionString.includes('localhost') ? false : { rejectUnauthorized: false },
      max: 10,
    })
  : null;

export function db(): Pool {
  if (!pool) {
    throw new Error('DATABASE_URL is not configured in backend/.env');
  }
  return pool;
}

export async function getDbHealth(): Promise<{
  connected: boolean;
  mode: string;
  tablesCount?: number;
  error?: string;
}> {
  if (!pool) {
    return { connected: false, mode: 'in-memory-dev' };
  }
  try {
    const res = await pool.query(
      `SELECT COUNT(*)::int AS count FROM information_schema.tables WHERE table_schema = 'public'`,
    );
    return {
      connected: true,
      mode: 'supabase-postgis',
      tablesCount: res.rows[0]?.count ?? 0,
    };
  } catch (err) {
    return {
      connected: false,
      mode: 'supabase-error',
      error: err instanceof Error ? err.message : String(err),
    };
  }
}
