import 'dotenv/config';
import cors from 'cors';
import express from 'express';
import http from 'http';
import jwt from 'jsonwebtoken';
import { Server as SocketIOServer } from 'socket.io';
import { getDbHealth } from './db/pg';
import { AuthPayload, JWT_SECRET } from './middleware/auth';
import { adminRouter } from './routes/admin.routes';
import { authRouter } from './routes/auth.routes';
import { createChatAndFeeRouter } from './routes/chat-fees.routes';
import { ownerRouter } from './routes/owner.routes';
import { publicRouter, venuesRouter } from './routes/venues.routes';

export function createApp() {
  const app = express();
  const server = http.createServer(app);
  const io = new SocketIOServer(server, {
    cors: { origin: process.env.CORS_ORIGIN || '*' },
  });

  // Socket.io Multi-Device Room Join (Owner Home Phone + Manager Site Phone join same user:<id> room)
  io.use((socket, next) => {
    const token = socket.handshake.auth?.token;
    if (!token) return next(new Error('Unauthorized socket'));
    try {
      const payload = jwt.verify(String(token), JWT_SECRET) as AuthPayload;
      socket.data.auth = payload;
      return next();
    } catch {
      return next(new Error('Invalid socket token'));
    }
  });

  io.on('connection', (socket) => {
    const auth = socket.data.auth as AuthPayload;
    socket.join(`user:${auth.userId}`);
  });

  app.use(cors({ origin: process.env.CORS_ORIGIN || '*' }));
  app.use(express.json({ limit: '5mb' }));

  app.get('/health', async (_req, res) => {
    const db = await getDbHealth();
    res.json({
      service: 'CourtBook API',
      tagline: 'Find your court, Book your game',
      status: 'ok',
      database: db,
    });
  });

  app.use('/api/v1/auth', authRouter);
  app.use('/api/v1/venues', venuesRouter);
  app.use('/api/v1', publicRouter);
  app.use('/api/v1/owner', ownerRouter);
  app.use('/api/v1', createChatAndFeeRouter(io));
  app.use('/api/v1/admin', adminRouter);

  return { app, server, io };
}

if (require.main === module) {
  const port = Number(process.env.PORT || 4000);
  const { server } = createApp();
  server.listen(port, () => {
    console.log(`CourtBook API + Socket.io running at http://localhost:${port}`);
  });
}
