import { NextFunction, Request, Response } from 'express';
import jwt from 'jsonwebtoken';
import { db } from '../db/pg';
import { UserRole } from '../types/models';

export const JWT_SECRET = process.env.JWT_SECRET || 'courtbook_dev_secret_change_in_prod';

export interface AuthPayload {
  userId: string;
  sessionId: string;
  role: UserRole;
}

declare global {
  namespace Express {
    interface Request {
      auth?: AuthPayload;
    }
  }
}

export function signToken(payload: AuthPayload): string {
  return jwt.sign(payload, JWT_SECRET, { expiresIn: '30d' });
}

export async function requireAuth(req: Request, res: Response, next: NextFunction): Promise<void> {
  const header = req.headers.authorization;
  if (!header || !header.startsWith('Bearer ')) {
    res.status(401).json({ error: 'Missing Bearer token' });
    return;
  }
  try {
    const decoded = jwt.verify(header.slice(7), JWT_SECRET) as AuthPayload;
    const { rows } = await db().query(
      `SELECT id FROM user_sessions WHERE id = $1 AND user_id = $2 AND is_revoked = false`,
      [decoded.sessionId, decoded.userId],
    );
    if (rows.length === 0) {
      res.status(401).json({ error: 'Device session was revoked. Please login again.' });
      return;
    }
    await db().query(`UPDATE user_sessions SET last_active_at = NOW() WHERE id = $1`, [
      decoded.sessionId,
    ]);
    req.auth = decoded;
    next();
  } catch {
    res.status(401).json({ error: 'Invalid or expired token' });
  }
}

export function requireRole(...roles: UserRole[]) {
  return (req: Request, res: Response, next: NextFunction): void => {
    if (!req.auth || !roles.includes(req.auth.role)) {
      res.status(403).json({ error: 'Forbidden: insufficient role permissions' });
      return;
    }
    next();
  };
}
