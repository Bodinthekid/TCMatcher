/**
 * Rotas dos utilizadores: /api/users (registo, login e foto de perfil).
 */
const express = require('express');
const router = express.Router();
const userController = require('../controllers/userController');
const auth = require('../middleware/auth');
const uploadAvatar = require('../middleware/uploadAvatar');

router.get('/', auth, userController.getUsers);
router.post('/me/avatar', auth, uploadAvatar, userController.uploadMyAvatar);
// Apagar a própria conta (pede a palavra-passe)
router.delete('/me', auth, userController.deleteMyAccount);
router.post('/register', userController.registerUser);
router.post('/login', userController.loginUser);

module.exports = router;
