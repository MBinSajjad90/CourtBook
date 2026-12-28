import { Router } from 'express';
import { Server as SocketIOServer } from 'socket.io';
import { z } from 'zod';
import { newId, store } from '../db/store';
import { requireAuth } from '../middleware/auth';

export function createChatAndFeeRouter(io: SocketIOServer): Router {
  const router = Router();
  router.use(requireAuth);

  /** GET /api/v1/chats — Player threads or Owner/Manager synced inbox */
  router.get('/chats', (req, res) => {
    const uid = req.auth!.userId;
    const threads = store.threads.filter((t) => t.playerId === uid || t.ownerId === uid);
    return res.json({ count: threads.length, threads });
  });

  /** GET /api/v1/chats/:threadId/messages */
  router.get('/chats/:threadId/messages', (req, res) => {
    const thread = store.threads.find((t) => t.id === req.params.threadId);
    if (!thread) return res.status(404).json({ error: 'Thread not found' });
    if (thread.playerId !== req.auth!.userId && thread.ownerId !== req.auth!.userId) {
      return res.status(403).json({ error: 'Forbidden' });
    }
    const messages = store.messages.filter((m) => m.threadId === thread.id);
    return res.json({ thread, messages });
  });

  /** POST /api/v1/chats/send — Creates thread if needed & broadcasts to ALL owner/manager devices */
  const sendSchema = z.object({
    venueId: z.string(),
    body: z.string().min(1).max(1000),
    threadId: z.string().optional(),
  });

  router.post('/chats/send', (req, res) => {
    const parsed = sendSchema.safeParse(req.body);
    if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

    const venue = store.venues.find((v) => v.id === parsed.data.venueId);
    if (!venue) return res.status(404).json({ error: 'Venue not found' });

    let thread = parsed.data.threadId
      ? store.threads.find((t) => t.id === parsed.data.threadId)
      : store.threads.find((t) => t.venueId === venue.id && t.playerId === req.auth!.userId);

    if (!thread) {
      thread = {
        id: newId(),
        venueId: venue.id,
        venueName: venue.name,
        playerId: req.auth!.userId,
        ownerId: venue.ownerId,
        lastMessageAt: new Date().toISOString(),
      };
      store.threads.push(thread);
    }

    const msg = {
      id: newId(),
      threadId: thread.id,
      senderId: req.auth!.userId,
      body: parsed.data.body,
      isRead: false,
      createdAt: new Date().toISOString(),
    };
    store.messages.push(msg);
    thread.lastMessageAt = msg.createdAt;

    // Broadcast live to both Player and ALL active Owner/Manager mobile sessions
    io.to(`user:${thread.playerId}`).emit('chat:message', msg);
    io.to(`user:${thread.ownerId}`).emit('chat:message', msg);

    return res.status(201).json({ threadId: thread.id, message: msg });
  });

  /** POST /api/v1/fees — 'Pay Fee' Button submission to Verified Owner Account */
  const feeSchema = z.object({
    venueId: z.string(),
    slotId: z.string().optional(),
    amountPkr: z.number().int().min(100),
    method: z.enum(['jazzcash', 'easypaisa', 'raast', 'bank']),
    txnRef: z.string().min(3).max(80),
    proofImgUrl: z.string().optional(),
  });

  router.post('/fees', (req, res) => {
    const parsed = feeSchema.safeParse(req.body);
    if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

    const venue = store.venues.find((v) => v.id === parsed.data.venueId);
    if (!venue) return res.status(404).json({ error: 'Venue not found' });

    const payment = {
      id: newId(),
      venueId: venue.id,
      slotId: parsed.data.slotId,
      playerId: req.auth!.userId,
      amountPkr: parsed.data.amountPkr,
      method: parsed.data.method,
      txnRef: parsed.data.txnRef,
      proofImgUrl: parsed.data.proofImgUrl,
      status: 'submitted' as const,
      createdAt: new Date().toISOString(),
    };
    store.feePayments.push(payment);

    // Notify ALL logged-in devices of the Owner (Home + Site Manager) immediately
    io.to(`user:${venue.ownerId}`).emit('fee:submitted', payment);

    return res.status(201).json({
      message: 'Fee payment submitted; Owner and Site Manager notified',
      payment,
    });
  });

  /** PATCH /api/v1/fees/:id/status — Owner or Manager confirms/disputes fee */
  router.patch('/fees/:id/status', (req, res) => {
    const payment = store.feePayments.find((f) => f.id === req.params.id);
    if (!payment) return res.status(404).json({ error: 'Payment not found' });

    const status = req.body?.status;
    if (!['confirmed', 'disputed'].includes(status)) {
      return res.status(400).json({ error: 'Status must be confirmed or disputed' });
    }
    payment.status = status;

    // Auto-mark slot as booked when fee is confirmed
    if (status === 'confirmed' && payment.slotId) {
      const slot = store.slots.find((s) => s.id === payment.slotId);
      if (slot) slot.status = 'booked';
    }

    io.to(`user:${payment.playerId}`).emit('fee:updated', payment);
    return res.json({ message: `Fee marked ${status}`, payment });
  });

  return router;
}
