/**
 * Rotas dos torneios: /api/tournaments (leitura pública; criar/editar exige sessão).
 */
const express = require('express');
const router = express.Router();
const auth = require('../middleware/auth');
const optionalAuth = require('../middleware/optionalAuth');
const tournamentController = require('../controllers/tournamentController');

// Leitura: sessão opcional (com sessão também aparecem os privados que o utilizador pode ver)
router.get('/', optionalAuth, tournamentController.getAllTournaments);
router.get('/public', tournamentController.getPublicTournaments);
router.get('/:id/participants', optionalAuth, tournamentController.getTournamentParticipants);

router.post('/', auth, tournamentController.createTournament);
router.put('/:id', auth, tournamentController.updateTournament);
router.delete('/:id', auth, tournamentController.deleteTournament);
router.post('/:id/join', auth, tournamentController.joinTournament);
router.post('/:id/finish', auth, tournamentController.finishTournament);

module.exports = router;
