import { NextFunction, Request, Response } from 'express';
import jwt from 'jsonwebtoken';
import { store } from '../db/store';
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

export function requireAuth(req: Request, res: Response, next: NextFunction): void {
  const header = req.headers.authorization;
  if (!header || !header.startsWith('Bearer ')) {
    res.status(401).json({ error: 'Missing Bearer token' });
    return;
  }
  try {
    const decoded = jwt.verify(header.slice(7), JWT_SECRET) as AuthPayload;
    const session = store.sessions.find((s) => s.id === decoded.sessionId && !s.isRevoked);
    if (!session) {
      res.status(401).json({ error: 'Device session was revoked. Please login again.' });
      return;
    }
    session.lastActiveAt = new Date().toISOString();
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
