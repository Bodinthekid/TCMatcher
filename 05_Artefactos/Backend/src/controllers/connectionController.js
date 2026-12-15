/**
 * Conexões entre utilizadores (pedido -> aceite/recusado). Cria notificações quando
 * alguém envia ou aceita um pedido.
 */
const db = require('../config/data_base');
const Connection = require('../models/Connection');
const Notification = require('../models/Notification');

async function getUserName(userId) {
  const [rows] = await db.query('SELECT name FROM users WHERE id = ? LIMIT 1', [userId]);
  return rows[0]?.name || 'A player';
}

/** Corre `work(conn)` numa transação. */
async function inTransaction(work) {
  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();
    const result = await work(conn);
    await conn.commit();
    return result;
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally {
    conn.release();
  }
}

// POST /api/connections/request/:targetUserId
exports.sendRequest = async (req, res) => {
  try {
    const requesterId = Number(req.user.id);
    const addresseeId = Number(req.params.targetUserId);

    if (!Number.isInteger(addresseeId) || addresseeId <= 0) {
      return res.status(400).json({ message: 'Invalid target user.' });
    }
    if (requesterId === addresseeId) {
      return res.status(400).json({ message: 'You cannot send a connection request to yourself.' });
    }

    // Tudo com o par bloqueado: dois toques seguidos não criam pedidos repetidos
    const outcome = await inTransaction(async (conn) => {
      if ((await Connection.lockPair(conn, requesterId, addresseeId)) < 2) {
        return { notFound: true };
      }
      const existing = await Connection.findLatestBetween(requesterId, addresseeId, conn);

      if (existing?.status_id === Connection.STATUS_ID.ACCEPTED) {
        return { status: 'ACCEPTED', id: existing.id };
      }

      if (existing?.status_id === Connection.STATUS_ID.PENDING) {
        // O outro já me tinha pedido: aceitar automaticamente
        if (Number(existing.requester_id) === addresseeId) {
          await Connection.updateStatus(existing.id, Connection.STATUS_ID.ACCEPTED, conn);
          await Connection.deleteOtherPending(requesterId, addresseeId, existing.id, conn);
          return { status: 'ACCEPTED', id: existing.id, notify: 'ACCEPTED' };
        }
        return { status: 'PENDING_SENT', id: existing.id };
      }

      const id = await Connection.createPending(requesterId, addresseeId, conn);
      return { status: 'PENDING_SENT', id, notify: 'REQUEST', created: true };
    });

    if (outcome.notFound) return res.status(404).json({ message: 'User not found.' });

    if (outcome.notify) {
      const requesterName = await getUserName(requesterId);
      await Notification.create(
        outcome.notify === 'ACCEPTED'
          ? {
              userId: addresseeId,
              typeId: Notification.TYPE.CONNECTION,
              title: 'Connection request accepted!',
              subtitle: `${requesterName} accepted your connection request.`,
              actionType: 'CONNECTION_ACCEPTED',
              referenceId: outcome.id,
            }
          : {
              userId: addresseeId,
              typeId: Notification.TYPE.CONNECTION,
              title: 'New connection request',
              subtitle: `${requesterName} wants to connect with you.`,
              actionType: 'CONNECTION_REQUEST',
              referenceId: outcome.id,
            }
      );
    }

    return res.status(outcome.created ? 201 : 200).json({
      success: true,
      status: outcome.status,
      connection_id: outcome.id,
    });
  } catch (error) {
    console.error('Error sending connection request:', error);
    return res.status(500).json({ message: 'Internal server error while sending connection request.' });
  }
};

// PATCH /api/connections/:connectionId/respond  { action: 'ACCEPT' | 'DECLINE' }
exports.respondRequest = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const connectionId = Number(req.params.connectionId);
    const action = String(req.body?.action || '').toUpperCase();

    if (!Number.isInteger(connectionId) || connectionId <= 0) {
      return res.status(400).json({ message: 'Invalid connection ID.' });
    }
    if (!['ACCEPT', 'DECLINE'].includes(action)) {
      return res.status(400).json({ message: "Invalid action. Use 'ACCEPT' or 'DECLINE'." });
    }

    const outcome = await inTransaction(async (conn) => {
      const found = await Connection.findById(connectionId, conn);
      if (!found) return { error: [404, 'Connection request not found.'] };
      if (Number(found.addressee_id) !== userId) {
        return { error: [403, 'Only the addressee can respond to this request.'] };
      }
      const otherId = Number(found.requester_id);
      await Connection.lockPair(conn, userId, otherId);

      // Estado atual do par (pode já estar aceite por outro pedido repetido)
      const current = await Connection.findLatestBetween(userId, otherId, conn);
      if (current?.status_id === Connection.STATUS_ID.ACCEPTED) {
        // Responder outra vez (ex.: dois toques em "Aceitar") não é um erro
        if (action === 'ACCEPT') return { status: 'ACCEPTED', id: current.id, otherId };
        return { error: [400, 'You are already connected with this player.'] };
      }

      const row = await Connection.findById(connectionId, conn, { forUpdate: true });
      if (row.status_id !== Connection.STATUS_ID.PENDING) {
        if (action === 'DECLINE' && row.status_id === Connection.STATUS_ID.DECLINED) {
          return { status: 'DECLINED', id: connectionId, otherId };
        }
        return { error: [400, 'This request has already been answered.'] };
      }

      if (action === 'ACCEPT') {
        await Connection.updateStatus(connectionId, Connection.STATUS_ID.ACCEPTED, conn);
        await Connection.deleteOtherPending(userId, otherId, connectionId, conn);
        return { status: 'ACCEPTED', id: connectionId, otherId, notify: true };
      }
      await Connection.updateStatus(connectionId, Connection.STATUS_ID.DECLINED, conn);
      await Connection.deleteOtherPending(userId, otherId, connectionId, conn);
      return { status: 'DECLINED', id: connectionId, otherId };
    });

    if (outcome.error) {
      return res.status(outcome.error[0]).json({ message: outcome.error[1] });
    }

    if (outcome.notify) {
      const responderName = await getUserName(userId);
      await Notification.create({
        userId: outcome.otherId,
        typeId: Notification.TYPE.CONNECTION,
        title: 'Connection accepted!',
        subtitle: `${responderName} accepted your connection request.`,
        actionType: 'CONNECTION_ACCEPTED',
        referenceId: outcome.id,
      });
    }

    return res.status(200).json({
      success: true,
      status: outcome.status,
      connection_id: outcome.id,
    });
  } catch (error) {
    console.error('Error responding to connection request:', error);
    return res.status(500).json({ message: 'Internal server error while responding to request.' });
  }
};

exports.getUserConnections = async (req, res) => {
  try {
    const currentUserId = Number(req.user.id);
    const targetUserId = Number(req.params.userId);

    if (!Number.isInteger(targetUserId) || targetUserId <= 0) {
      return res.status(400).json({ message: 'Invalid user ID.' });
    }

    const connections = await Connection.listAcceptedByUserId(targetUserId);

    let relationStatus = 'NONE';
    let relationConnectionId = null;

    if (currentUserId !== targetUserId) {
      const latest = await Connection.findLatestBetween(currentUserId, targetUserId);
      if (latest && latest.status_id !== Connection.STATUS_ID.DECLINED) {
        relationConnectionId = latest.id;
        if (latest.status_id === Connection.STATUS_ID.ACCEPTED) {
          relationStatus = 'ACCEPTED';
        } else if (Number(latest.requester_id) === currentUserId) {
          relationStatus = 'PENDING_SENT';
        } else {
          relationStatus = 'PENDING_RECEIVED';
        }
      }
    }

    return res.status(200).json({
      success: true,
      connections_count: connections.length,
      relation_status: relationStatus,
      relation_connection_id: relationConnectionId,
      connections,
    });
  } catch (error) {
    console.error('Error fetching user connections:', error);
    return res.status(500).json({ message: 'Internal server error while fetching connections.' });
  }
};

exports.getMyPendingRequests = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const requests = await Connection.listPendingReceived(userId);

    return res.status(200).json({
      success: true,
      pending_count: requests.length,
      requests,
    });
  } catch (error) {
    console.error('Error fetching pending requests:', error);
    return res.status(500).json({ message: 'Internal server error while fetching pending requests.' });
  }
};

exports.removeConnection = async (req, res) => {
  try {
    const userId = Number(req.user.id);
    const targetUserId = Number(req.params.targetUserId);

    if (!Number.isInteger(targetUserId) || targetUserId <= 0) {
      return res.status(400).json({ message: 'Invalid user ID.' });
    }

    await Connection.removeBetween(userId, targetUserId);

    return res.status(200).json({
      success: true,
      status: 'NONE',
    });
  } catch (error) {
    console.error('Error removing connection:', error);
    return res.status(500).json({ message: 'Internal server error while removing connection.' });
  }
};
