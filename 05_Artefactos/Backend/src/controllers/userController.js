const fs = require('fs');
const path = require('path');
const User = require('../models/User');
const db = require('../config/data_base'); // para transações ou inserções adicionais
const jwt = require('jsonwebtoken');

// Listar todos os utilizadores
exports.getUsers = async (req, res) => {
  try {
    const users = await User.findAll();
    return res.status(200).json(users);
  } catch (error) {
    console.error('Erro ao listar utilizadores:', error);
    return res.status(500).json({ message: 'Erro interno no servidor.', error: error.message });
  }
};

/**
 * POST /api/users/me/avatar
 * Atualiza a foto de perfil do utilizador autenticado (`req.user.id`) a partir do
 * ficheiro processado pelo Multer (`req.file`), gravando o caminho relativo em
 * `users.avatar_url` e removendo o ficheiro local antigo caso exista.
 */
exports.uploadMyAvatar = async (req, res) => {
  try {
    const userId = req.user.id;

    // Garante que uma imagem foi enviada no campo `avatar`
    if (!req.file) {
      return res.status(400).json({ message: 'Nenhuma imagem enviada.' });
    }

    // Consulta o avatar anterior antes de atualizar o registo
    const [rows] = await db.query('SELECT avatar_url FROM users WHERE id = ?', [userId]);
    const oldAvatarUrl = rows[0]?.avatar_url;

    // Caminho relativo público servido via `app.use('/uploads', ...)`
    const relativeUrl = `/uploads/avatars/${req.file.filename}`;

    // Atualiza a coluna `avatar_url` na tabela `users`
    await db.query('UPDATE users SET avatar_url = ? WHERE id = ?', [relativeUrl, userId]);

    // Remove do disco o ficheiro local anterior se pertencer à pasta de avatares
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

// Registar um novo utilizador (PLAYER ou STORE)
exports.registerUser = async (req, res) => {
  try {
    const { 
      name, 
      email, 
      password, 
      account_type = 'PLAYER', 
      latitude, 
      longitude,
      // Dados adicionais caso seja Loja:
      store_name, 
      address, 
      phone, 
      opening_hours 
    } = req.body;

    // 1. Validação básica
    if (!name || !email || !password) {
      return res.status(400).json({ message: 'Nome, email e password são obrigatórios.' });
    }

    // 2. Verificar se o email já existe
    const existingUser = await User.findByEmail(email);
    if (existingUser) {
      return res.status(409).json({ message: 'Este email já está registado.' });
    }

    // 3. Mapear o tipo de conta (string) para o respetivo ID da tabela de referência
    // 1 = PLAYER, 2 = STORE, 3 = ADMIN
    let account_type_id = 1; // Padrão: PLAYER
    if (account_type === 'STORE') {
      account_type_id = 2;
    } else if (account_type === 'ADMIN') {
      account_type_id = 3;
    }

    // 4. Criar o utilizador base na tabela 'users' usando account_type_id
    const userId = await User.create({ 
      name, 
      email, 
      password, 
      account_type_id, 
      latitude, 
      longitude 
    });

    // 5. Se o tipo de conta for STORE (id = 2), criar também o registo na tabela 'stores'
    if (account_type_id === 2) {
      if (!store_name || !address) {
        return res.status(400).json({ 
          message: 'Utilizador criado, mas os campos store_name e address são obrigatórios para contas do tipo STORE.' 
        });
      }

      const storeSql = `
        INSERT INTO stores (user_id, store_name, address, phone, opening_hours)
        VALUES (?, ?, ?, ?, ?)
      `;
      await db.execute(storeSql, [userId, store_name, address, phone, opening_hours]);
    }

    return res.status(201).json({ 
      message: `Conta de ${account_type} registada com sucesso!`, 
      userId 
    });

  } catch (error) {
    console.error('Erro ao registar utilizador:', error);
    return res.status(500).json({ message: 'Erro interno ao registar utilizador.', error: error.message });
  }
};

// Efetuar Login de Utilizador
exports.loginUser = async (req, res) => {
  try {
    const { email, password } = req.body;

    // 1. Validação básica dos campos
    if (!email || !password) {
      return res.status(400).json({ message: 'Email e password são obrigatórios.' });
    }

    // 2. Procurar o utilizador na base de dados pelo email
    const user = await User.findByEmail(email);
    if (!user) {
      return res.status(401).json({ message: 'Email ou palavra-passe incorretos.' });
    }

    // 3. Verificar se a palavra-passe coincide
    if (user.password !== password) {
      return res.status(401).json({ message: 'Email ou palavra-passe incorretos.' });
    }

    // 4. Sucesso: Gera o token JWT e retorna os dados essenciais do utilizador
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