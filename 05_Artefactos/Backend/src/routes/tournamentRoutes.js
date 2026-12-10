const express = require('express');
const router = express.Router();
const tournamentController = require('../controllers/tournamentController');

// Rota getAllTournaments para trazer tanto públicos como privados
router.get('/', tournamentController.getAllTournaments);

// Rota POST para criar um torneio (casual ou oficial)
router.post('/', tournamentController.createTournament);

// Rota GET para listar os torneios públicos disponíveis
router.get('/public', tournamentController.getPublicTournaments);

// Rota GET para listar os participantes inscritos num torneio específico
router.get('/:id/participants', tournamentController.getTournamentParticipants);

// Rota PUT para atualizar um torneio existente por ID
router.put('/:id', tournamentController.updateTournament);

// Rota DELETE para apagar/cancelar um torneio por ID
router.delete('/:id', tournamentController.deleteTournament);

// Rota POST para juntar-se a um torneio
router.post('/:id/join', tournamentController.joinTournament);

module.exports = router;