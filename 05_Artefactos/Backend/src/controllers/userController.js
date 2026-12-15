/**
 * Utilizadores: registo (cria users + a linha da subclasse players/stores),
 * login (devolve um token JWT válido 7 dias) e upload da foto de perfil.
 */
const fs = require('fs');
const path = require('path');
const User = require('../models/User');
const db = require('../config/data_base');
const jwt = require('jsonwebtoken');

exports.getUsers = async (req, res) => {
  try {
    const users = await User.findAll();
    return res.status(200).json(users);
  } catch (error) {
    console.error('Error listing users:', error);
    return res.status(500).json({ message: 'Internal server error.', error: error.message });
  }
};

exports.uploadMyAvatar = async (req, res) => {
  try {
    const userId = req.user.id;

    if (!req.file) {
      return res.status(400).json({ message: 'No image was uploaded.' });
    }

    const [rows] = await db.query('SELECT avatar_url FROM users WHERE id = ?', [userId]);
    const oldAvatarUrl = rows[0]?.avatar_url;

    const relativeUrl = `/uploads/avatars/${req.file.filename}`;

    await db.query('UPDATE users SET avatar_url = ? WHERE id = ?', [relativeUrl, userId]);

    if (
      typeof oldAvatarUrl === 'string' &&
      oldAvatarUrl.startsWith('/uploads/avatars/')
    ) {
      const oldDiskPath = path.join(__dirname, '../..', oldAvatarUrl);
      fs.promises.unlink(oldDiskPath).catch(() => {});
    }

    const fullUrl = `${req.protocol}://${req.get('host')}${relativeUrl}`;

    return res.status(200).json({
      success: true,
      message: 'Profile picture updated successfully.',
      avatar_url: relativeUrl,
      full_avatar_url: fullUrl,
    });
  } catch (error) {
    console.error('Error updating avatar:', error);
    return res.status(500).json({ message: 'Internal error saving the profile picture.' });
  }
};

exports.registerUser = async (req, res) => {
  const conn = await db.getConnection();
  try {
    const {
      name,
      email,
      password,
      account_type = 'PLAYER',
      latitude,
      longitude,
      store_name,
      address,
      phone,
      opening_hours,
    } = req.body;

    const cleanName = typeof name === 'string' ? name.trim() : '';
    const cleanEmail = typeof email === 'string' ? email.trim().toLowerCase() : '';
    const cleanPassword = typeof password === 'string' ? password : '';
    const normalizedType = String(account_type || 'PLAYER').trim().toUpperCase();

    if (!cleanName || !cleanEmail || !cleanPassword) {
      return res.status(400).json({ message: 'Name, email and password are required.' });
    }

    if (!['PLAYER', 'STORE'].includes(normalizedType)) {
      return res.status(400).json({ message: 'Invalid account type. Use PLAYER or STORE.' });
    }

    const cleanStoreName = typeof store_name === 'string' ? store_name.trim() : '';
    const cleanAddress = typeof address === 'string' ? address.trim() : '';

    if (normalizedType === 'STORE' && (!cleanStoreName || !cleanAddress)) {
      return res.status(400).json({
        message: 'The store_name and address fields are required for STORE accounts.',
      });
    }

    const existingUser = await User.findByEmail(cleanEmail);
    if (existingUser) {
      return res.status(409).json({ message: 'This email is already registered.' });
    }

    const account_type_id = normalizedType === 'STORE' ? 2 : 1;

    await conn.beginTransaction();

    const [userRes] = await conn.execute(
      `INSERT INTO users (name, email, password, account_type_id, latitude, longitude)
       VALUES (?, ?, ?, ?, ?, ?)`,
      [cleanName, cleanEmail, cleanPassword, account_type_id, latitude ?? null, longitude ?? null]
    );
    const userId = userRes.insertId;

    // Especialização: cada conta fica logo com a linha da sua subclasse.
    if (account_type_id === 2) {
      await conn.execute(
        `INSERT INTO stores (user_id, store_name, address, phone, opening_hours)
         VALUES (?, ?, ?, ?, ?)`,
        [userId, cleanStoreName, cleanAddress, phone ?? null, opening_hours ?? null]
      );
    } else {
      await conn.execute('INSERT INTO players (user_id) VALUES (?)', [userId]);
    }

    await conn.commit();

    return res.status(201).json({
      message: `${normalizedType} account registered successfully!`,
      userId,
    });
  } catch (error) {
    await conn.rollback();
    if (error.code === 'ER_DUP_ENTRY') {
      return res.status(409).json({ message: 'This email is already registered.' });
    }
    console.error('Error registering user:', error);
    return res.status(500).json({ message: 'Internal error registering user.', error: error.message });
  } finally {
    conn.release();
  }
};

exports.loginUser = async (req, res) => {
  try {
    const { email, password } = req.body;
    const cleanEmail = typeof email === 'string' ? email.trim().toLowerCase() : '';

    if (!cleanEmail || !password) {
      return res.status(400).json({ message: 'Email and password are required.' });
    }

    const user = await User.findByEmail(cleanEmail);
    if (!user || user.password !== password) {
      return res.status(401).json({ message: 'Incorrect email or password.' });
    }

    if (!process.env.JWT_SECRET) {
      console.error('JWT_SECRET is not set in .env');
      return res.status(500).json({ message: 'Authentication configuration error.' });
    }

    const token = jwt.sign(
      { id: user.id, account_type: user.account_type },
      process.env.JWT_SECRET,
      { expiresIn: '7d' }
    );

    return res.status(200).json({
      message: 'Logged in successfully!',
      token,
      user: {
        id: user.id,
        name: user.name,
        email: user.email,
        account_type: user.account_type,
        avatar_url: user.avatar_url ?? null,
      },
    });
  } catch (error) {
    console.error('Error logging in:', error);
    return res.status(500).json({ message: 'Internal error logging in.', error: error.message });
  }
};

// ---------------------------------------------------------------------------
// Apagar a própria conta
// ---------------------------------------------------------------------------

/** Apaga um ficheiro de /uploads/<pasta>/ (avatar, banner) sem falhar. */
function removeUpload(relativeUrl, folder) {
  if (typeof relativeUrl !== 'string' || !relativeUrl.startsWith(`/uploads/${folder}/`)) return;
  fs.promises.unlink(path.join(__dirname, '../..', relativeUrl)).catch(() => {});
}

/**
 * DELETE /api/users/me   Body: { password }
 * Apaga a conta da sessão e tudo o que lhe pertence. As FKs da BD (v2.5) estão
 * em ON DELETE CASCADE: perfil de jogador/loja, ligações, mensagens, partidas
 * criadas, torneios organizados, comunidades criadas, notificações, etc.
 */
exports.deleteMyAccount = async (req, res) => {
  const conn = await db.getConnection();
  try {
    const userId = Number(req.user.id);
    const password = typeof req.body?.password === 'string' ? req.body.password : '';
    if (!password) {
      return res.status(400).json({ message: 'Enter your password to delete your account.' });
    }

    const [rows] = await conn.query(
      `SELECT u.id, u.password, u.avatar_url, s.banner_url
       FROM users u LEFT JOIN stores s ON s.user_id = u.id
       WHERE u.id = ? LIMIT 1`,
      [userId]
    );
    const user = rows[0];
    if (!user) return res.status(404).json({ message: 'Account not found.' });
    // Mesma verificação do login
    if (user.password !== password) {
      return res.status(401).json({ message: 'Incorrect password.' });
    }

    await conn.beginTransaction();
    await conn.query('DELETE FROM users WHERE id = ?', [userId]);
    await conn.commit();

    removeUpload(user.avatar_url, 'avatars');
    removeUpload(user.banner_url, 'banners');

    return res.status(200).json({ success: true, message: 'Your account was deleted.' });
  } catch (error) {
    await conn.rollback().catch(() => {});
    if (error.code === 'ER_ROW_IS_REFERENCED_2' || error.errno === 1451) {
      console.error('Delete account blocked by a foreign key (run upgrade.sql to 2.5):', error.sqlMessage);
      return res.status(409).json({
        message: 'The account could not be deleted because of linked data. Please contact support.',
      });
    }
    console.error('Error deleting account:', error);
    return res.status(500).json({ message: 'Internal error while deleting the account.' });
  } finally {
    conn.release();
  }
};
