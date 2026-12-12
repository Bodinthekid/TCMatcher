const db = require('../config/data_base'); // ajusta se o ficheiro em src/config/ tiver outro nome

exports.getMyNotifications = async (req, res) => {
  const userId = req.user.id;

  try {
    const [rows] = await db.query(
      `SELECT n.id, nt.code AS type, n.title, n.subtitle, n.is_read, n.created_at
       FROM notifications n
       JOIN notification_types nt ON nt.id = n.type_id
       WHERE n.user_id = ?
         AND n.created_at >= DATE_SUB(NOW(), INTERVAL 30 DAY)
       ORDER BY n.created_at DESC`,
      [userId]
    );

    const sevenDaysAgo = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000);
    const lastWeek = [];
    const lastMonth = [];

    for (const row of rows) {
      const createdAt = new Date(row.created_at);
      if (createdAt >= sevenDaysAgo) {
        lastWeek.push(row);
      } else {
        lastMonth.push(row);
      }
    }

    return res.json({
      last_week: lastWeek,
      last_month: lastMonth,
    });
  } catch (err) {
    console.error('Erro ao carregar notificações:', err);
    return res.status(500).json({ message: 'Failed to load notifications.' });
  }
};