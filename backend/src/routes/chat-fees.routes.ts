import { Router } from 'express';
import { Server as SocketIOServer } from 'socket.io';
import { z } from 'zod';
import { db } from '../db/pg';
import { requireAuth } from '../middleware/auth';

export function createChatAndFeeRouter(io: SocketIOServer): Router {
  const router = Router();
  router.use(requireAuth);

  /** GET /api/v1/chats — Player threads or Owner/Manager synced inbox */
  router.get('/chats', async (req, res) => {
    try {
      const { rows } = await db().query(
        `SELECT t.id, t.venue_id AS "venueId", v.name AS "venueName",
                t.player_id AS "playerId", t.owner_id AS "ownerId",
                t.last_message_at AS "lastMessageAt"
         FROM chat_threads t
         JOIN venues v ON v.id = t.venue_id
         WHERE t.player_id = $1 OR t.owner_id = $1
         ORDER BY t.last_message_at DESC`,
        [req.auth!.userId],
      );
      return res.json({ count: rows.length, threads: rows });
    } catch (err) {
      return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
    }
  });

  /** GET /api/v1/chats/:threadId/messages */
  router.get('/chats/:threadId/messages', async (req, res) => {
    try {
      const tRes = await db().query(`SELECT * FROM chat_threads WHERE id = $1`, [req.params.threadId]);
      if (tRes.rows.length === 0) return res.status(404).json({ error: 'Thread not found' });
      const thread = tRes.rows[0];
      if (thread.player_id !== req.auth!.userId && thread.owner_id !== req.auth!.userId) {
        return res.status(403).json({ error: 'Forbidden' });
      }
      const mRes = await db().query(
        `SELECT id, thread_id AS "threadId", sender_id AS "senderId", body,
                is_read AS "isRead", created_at AS "createdAt"
         FROM chat_messages WHERE thread_id = $1 ORDER BY created_at ASC`,
        [thread.id],
      );
      return res.json({ thread, messages: mRes.rows });
    } catch (err) {
      return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
    }
  });

  /** POST /api/v1/chats/send — Persists message in Supabase + broadcasts to ALL owner/manager phones */
  const sendSchema = z.object({
    venueId: z.string().uuid(),
    body: z.string().min(1).max(1000),
    threadId: z.string().uuid().optional(),
  });

  router.post('/chats/send', async (req, res) => {
    const parsed = sendSchema.safeParse(req.body);
    if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

    try {
      const vRes = await db().query(`SELECT id, owner_id FROM venues WHERE id = $1`, [parsed.data.venueId]);
      if (vRes.rows.length === 0) return res.status(404).json({ error: 'Venue not found' });
      const venue = vRes.rows[0];

      let threadId = parsed.data.threadId;
      let playerId = req.auth!.userId;
      let ownerId = venue.owner_id;

      if (!threadId) {
        const upRes = await db().query(
          `INSERT INTO chat_threads (venue_id, player_id, owner_id)
           VALUES ($1, $2, $3)
           ON CONFLICT (venue_id, player_id) DO UPDATE SET last_message_at = NOW()
           RETURNING id, player_id, owner_id`,
          [venue.id, req.auth!.userId, venue.owner_id],
        );
        threadId = upRes.rows[0].id;
        playerId = upRes.rows[0].player_id;
        ownerId = upRes.rows[0].owner_id;
      } else {
        const existing = await db().query(`SELECT player_id, owner_id FROM chat_threads WHERE id = $1`, [threadId]);
        if (existing.rows.length === 0) return res.status(404).json({ error: 'Thread not found' });
        playerId = existing.rows[0].player_id;
        ownerId = existing.rows[0].owner_id;
        await db().query(`UPDATE chat_threads SET last_message_at = NOW() WHERE id = $1`, [threadId]);
      }

      const msgRes = await db().query(
        `INSERT INTO chat_messages (thread_id, sender_id, body)
         VALUES ($1, $2, $3)
         RETURNING id, thread_id AS "threadId", sender_id AS "senderId", body,
                   is_read AS "isRead", created_at AS "createdAt"`,
        [threadId, req.auth!.userId, parsed.data.body],
      );
      const msg = msgRes.rows[0];

      io.to(`user:${playerId}`).emit('chat:message', msg);
      io.to(`user:${ownerId}`).emit('chat:message', msg);

      return res.status(201).json({ threadId, message: msg });
    } catch (err) {
      return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
    }
  });

  /** POST /api/v1/fees — Persists 'Pay Fee' submission in Supabase `fee_payments` */
  const feeSchema = z.object({
    venueId: z.string().uuid(),
    slotId: z.string().uuid().optional(),
    amountPkr: z.number().int().min(100),
    method: z.enum(['jazzcash', 'easypaisa', 'raast', 'bank']),
    txnRef: z.string().min(3).max(80),
    proofImgUrl: z.string().optional(),
  });

  router.post('/fees', async (req, res) => {
    const parsed = feeSchema.safeParse(req.body);
    if (!parsed.success) return res.status(400).json({ error: parsed.error.flatten() });

    try {
      const vRes = await db().query(`SELECT id, owner_id FROM venues WHERE id = $1`, [parsed.data.venueId]);
      if (vRes.rows.length === 0) return res.status(404).json({ error: 'Venue not found' });

      const fRes = await db().query(
        `INSERT INTO fee_payments (venue_id, slot_id, player_id, amount_pkr, method, txn_ref, proof_img_url, status)
         VALUES ($1, $2, $3, $4, $5, $6, $7, 'submitted')
         RETURNING id, venue_id AS "venueId", slot_id AS "slotId", player_id AS "playerId",
                   amount_pkr AS "amountPkr", method, txn_ref AS "txnRef", status, created_at AS "createdAt"`,
        [
          parsed.data.venueId,
          parsed.data.slotId || null,
          req.auth!.userId,
          parsed.data.amountPkr,
          parsed.data.method,
          parsed.data.txnRef,
          parsed.data.proofImgUrl || null,
        ],
      );
      const payment = fRes.rows[0];
      io.to(`user:${vRes.rows[0].owner_id}`).emit('fee:submitted', payment);

      return res.status(201).json({
        message: 'Fee payment saved in Supabase; Owner and Site Manager notified',
        payment,
      });
    } catch (err) {
      return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
    }
  });

  /** PATCH /api/v1/fees/:id/status — Owner/Manager confirms or disputes payment */
  router.patch('/fees/:id/status', async (req, res) => {
    const status = req.body?.status;
    if (!['confirmed', 'disputed'].includes(status)) {
      return res.status(400).json({ error: 'Status must be confirmed or disputed' });
    }
    try {
      const fRes = await db().query(
        `UPDATE fee_payments SET status = $1 WHERE id = $2
         RETURNING id, venue_id AS "venueId", slot_id AS "slotId", player_id AS "playerId", status`,
        [status, req.params.id],
      );
      if (fRes.rows.length === 0) return res.status(404).json({ error: 'Payment not found' });
      const payment = fRes.rows[0];

      if (status === 'confirmed' && payment.slotId) {
        await db().query(`UPDATE venue_slots SET status = 'booked', updated_at = NOW() WHERE id = $1`, [
          payment.slotId,
        ]);
      }

      io.to(`user:${payment.playerId}`).emit('fee:updated', payment);
      return res.json({ message: `Fee marked ${status}`, payment });
    } catch (err) {
      return res.status(500).json({ error: err instanceof Error ? err.message : 'Database error' });
    }
  });

  return router;
}
