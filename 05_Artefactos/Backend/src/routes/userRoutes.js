const express = require('express');
const router = express.Router();
const userController = require('../controllers/userController');
const auth = require('../middleware/auth');
const uploadAvatar = require('../middleware/uploadAvatar');

// GET Rota para listar todos os utilizadores (GET /api/users)
router.get('/', userController.getUsers);

// POST Rota autenticada para atualizar a foto de perfil do utilizador (POST /api/users/me/avatar)
router.post('/me/avatar', auth, uploadAvatar, userController.uploadMyAvatar);

// POST Rota para registar um novo utilizador (POST /api/users/register)
router.post('/register', userController.registerUser);

// POST Rota para autenticar utilizador e obter token JWT (POST /api/users/login)
router.post('/login', userController.loginUser);

module.exports = router;