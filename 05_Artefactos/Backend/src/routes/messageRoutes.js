const express = require('express');
const router = express.Router();
const messageController = require('../controllers/messageController');
const auth = require('../middleware/auth');

router.get('/dm/threads', auth, messageController.getDirectThreads);
router.get('/dm/contacts', auth, messageController.getDmContacts);
router.get('/dm/:otherUserId', auth, messageController.getDirectMessages);
router.post('/dm/:otherUserId', auth, messageController.sendDirectMessage);

module.exports = router;