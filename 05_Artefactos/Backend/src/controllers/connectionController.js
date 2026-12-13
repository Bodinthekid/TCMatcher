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

    const [targetRows] = await db.query('SELECT id FROM users WHERE id = ?', [addresseeId]);
    if (!targetRows.length) {
      return res.status(404).json({ message: 'User not found.' });
    }

    const existing = await Connection.findLatestBetween(requesterId, addresseeId);
    const requesterName = await getUserName(requesterId);

    if (existing) {
      if (existing.status_id === Connection.STATUS_ID.ACCEPTED) {
        return res.status(200).json({
          success: true,
          status: 'ACCEPTED',
          connection_id: existing.id,
        });
      }

      if (existing.status_id === Connection.STATUS_ID.PENDING) {
        if (Number(existing.requester_id) === addresseeId) {
          await Connection.updateStatus(existing.id, Connection.STATUS_ID.ACCEPTED);
          await Notification.create({
            userId: addresseeId,
            typeId: Notification.TYPE.CONNECTION,
            title: 'Connection request accepted!',
            subtitle: `${requesterName} accepted your connection request.`,
            actionType: 'CONNECTION_ACCEPTED',
            referenceId: existing.id,
          });
          return res.status(200).json({
            success: true,
            status: 'ACCEPTED',
            connection_id: existing.id,
          });
        }

        return res.status(200).json({
          success: true,
          status: 'PENDING_SENT',
          connection_id: existing.id,
        });
      }
    }

    const connectionId = await Connection.createPending(requesterId, addresseeId);

    await Notification.create({
      userId: addresseeId,
      typeId: Notification.TYPE.CONNECTION,
      title: 'New connection request',
      subtitle: `${requesterName} wants to connect with you.`,
      actionType: 'CONNECTION_REQUEST',
      referenceId: connectionId,
    });

    return res.status(201).json({
      success: true,
      status: 'PENDING_SENT',
      connection_id: connectionId,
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

    const conn = await Connection.findById(connectionId);
    if (!conn) {
      return res.status(404).json({ message: 'Connection request not found.' });
    }
    if (Number(conn.addressee_id) !== userId) {
      return res.status(403).json({ message: 'Only the addressee can respond to this request.' });
    }
    if (conn.status_id !== Connection.STATUS_ID.PENDING) {
      return res.status(400).json({ message: 'This request has already been answered.' });
    }

    const newStatusId =
      action === 'ACCEPT' ? Connection.STATUS_ID.ACCEPTED : Connection.STATUS_ID.DECLINED;

    await Connection.updateStatus(connectionId, newStatusId);

    if (action === 'ACCEPT') {
      const responderName = await getUserName(userId);
      await Notification.create({
        userId: conn.requester_id,
        typeId: Notification.TYPE.CONNECTION,
        title: 'Connection accepted!',
        subtitle: `${responderName} accepted your connection request.`,
        actionType: 'CONNECTION_ACCEPTED',
        referenceId: connectionId,
      });
    }

    return res.status(200).json({
      success: true,
      status: action === 'ACCEPT' ? 'ACCEPTED' : 'DECLINED',
      connection_id: connectionId,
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
