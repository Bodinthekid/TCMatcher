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
    console.error('Erro ao listar utilizadores:', error);
    return res.status(500).json({ message: 'Erro interno no servidor.', error: error.message });
  }
};

exports.uploadMyAvatar = async (req, res) => {
  try {
    const userId = req.user.id;

    if (!req.file) {
      return res.status(400).json({ message: 'Nenhuma imagem enviada.' });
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
      message: 'Foto de perfil atualizada com sucesso.',
      avatar_url: relativeUrl,
      full_avatar_url: fullUrl,
    });
  } catch (error) {
    console.error('Erro ao atualizar avatar:', error);
    return res.status(500).json({ message: 'Erro interno ao guardar a foto de perfil.' });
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
      return res.status(400).json({ message: 'Nome, email e password são obrigatórios.' });
    }

    if (!['PLAYER', 'STORE'].includes(normalizedType)) {
      return res.status(400).json({ message: 'Tipo de conta inválido. Usa PLAYER ou STORE.' });
    }

    const cleanStoreName = typeof store_name === 'string' ? store_name.trim() : '';
    const cleanAddress = typeof address === 'string' ? address.trim() : '';

    if (normalizedType === 'STORE' && (!cleanStoreName || !cleanAddress)) {
      return res.status(400).json({
        message: 'Os campos store_name e address são obrigatórios para contas do tipo STORE.',
      });
    }

    const existingUser = await User.findByEmail(cleanEmail);
    if (existingUser) {
      return res.status(409).json({ message: 'Este email já está registado.' });
    }

    const account_type_id = normalizedType === 'STORE' ? 2 : 1;

    await conn.beginTransaction();

    const [userRes] = await conn.execute(
      `INSERT INTO users (name, email, password, account_type_id, latitude, longitude)
       VALUES (?, ?, ?, ?, ?, ?)`,
      [cleanName, cleanEmail, cleanPassword, account_type_id, latitude ?? null, longitude ?? null]
    );
    const userId = userRes.insertId;

    if (account_type_id === 2) {
      await conn.execute(
        `INSERT INTO stores (user_id, store_name, address, phone, opening_hours)
         VALUES (?, ?, ?, ?, ?)`,
        [userId, cleanStoreName, cleanAddress, phone ?? null, opening_hours ?? null]
      );
    }

    await conn.commit();

    return res.status(201).json({
      message: `Conta de ${normalizedType} registada com sucesso!`,
      userId,
    });
  } catch (error) {
    await conn.rollback();
    if (error.code === 'ER_DUP_ENTRY') {
      return res.status(409).json({ message: 'Este email já está registado.' });
    }
    console.error('Erro ao registar utilizador:', error);
    return res.status(500).json({ message: 'Erro interno ao registar utilizador.', error: error.message });
  } finally {
    conn.release();
  }
};

exports.loginUser = async (req, res) => {
  try {
    const { email, password } = req.body;
    const cleanEmail = typeof email === 'string' ? email.trim().toLowerCase() : '';

    if (!cleanEmail || !password) {
      return res.status(400).json({ message: 'Email e password são obrigatórios.' });
    }

    const user = await User.findByEmail(cleanEmail);
    if (!user || user.password !== password) {
      return res.status(401).json({ message: 'Email ou palavra-passe incorretos.' });
    }

    if (!process.env.JWT_SECRET) {
      console.error('JWT_SECRET não definido no .env');
      return res.status(500).json({ message: 'Erro de configuração de autenticação.' });
    }

    const token = jwt.sign(
      { id: user.id, account_type: user.account_type },
      process.env.JWT_SECRET,
      { expiresIn: '7d' }
    );

    return res.status(200).json({
      message: 'Login efetuado com sucesso!',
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
    console.error('Erro ao efetuar login:', error);
    return res.status(500).json({ message: 'Erro interno ao efetuar login.', error: error.message });
  }
};
