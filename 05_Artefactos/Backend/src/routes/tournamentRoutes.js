const express = require('express');
const router = express.Router();
const auth = require('../middleware/auth');
const tournamentController = require('../controllers/tournamentController');

router.get('/', tournamentController.getAllTournaments);
router.get('/public', tournamentController.getPublicTournaments);
router.get('/:id/participants', tournamentController.getTournamentParticipants);

router.post('/', auth, tournamentController.createTournament);
router.put('/:id', auth, tournamentController.updateTournament);
router.delete('/:id', auth, tournamentController.deleteTournament);
router.post('/:id/join', auth, tournamentController.joinTournament);
router.post('/:id/finish', auth, tournamentController.finishTournament);

module.exports = router;
