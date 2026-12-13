/**
 * Notificações do utilizador: listar e marcar todas como lidas.
 */
const Notification = require('../models/Notification');

exports.getMyNotifications = async (req, res) => {
  const userId = Number(req.user.id);

  try {
    const rows = await Notification.findForUser(userId);

    const sevenDaysAgo = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000);
    const lastWeek = [];
    const lastMonth = [];
    let unreadCount = 0;

    for (const row of rows) {
      if (!row.is_read) unreadCount += 1;
      const createdAt = new Date(row.created_at);
      if (createdAt >= sevenDaysAgo) {
        lastWeek.push(row);
      } else {
        lastMonth.push(row);
      }
    }

    return res.status(200).json({
      success: true,
      unread_count: unreadCount,
      last_week: lastWeek,
      last_month: lastMonth,
    });
  } catch (err) {
    console.error('Error loading notifications:', err);
    return res.status(500).json({ message: 'Failed to load notifications.' });
  }
};

exports.markAllRead = async (req, res) => {
  try {
    await Notification.markAllRead(Number(req.user.id));
    return res.status(200).json({ success: true });
  } catch (err) {
    console.error('Error marking notifications as read:', err);
    return res.status(500).json({ message: 'Failed to mark notifications as read.' });
  }
};
