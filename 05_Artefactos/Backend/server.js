/**
 * Ponto de entrada da API TCMatcher (Node.js + Express).
 * - Carrega o .env, ativa JSON e CORS e serve as imagens enviadas em /uploads.
 * - Regista as rotas de cada área em /api/...
 * - De 5 em 5 minutos fecha as partidas cujo prazo de 24 h para o resultado expirou.
 */
require('dotenv').config();
const express = require('express');
const cors = require('cors');
const path = require('path');

// Inicializar a aplicação Express
const app = express();
const PORT = process.env.PORT || 3000;

// Middlewares essenciais
app.use(express.json());
app.use(cors());

// Servir ficheiros estáticos da pasta `uploads` (ex.: fotos de perfil em /uploads/avatars/...)
app.use('/uploads', express.static(path.join(__dirname, 'uploads')));

// Importar rotas
const userRoutes = require('./src/routes/userRoutes');
const storeRoutes = require('./src/routes/storeRoutes');
const tournamentRoutes = require('./src/routes/tournamentRoutes');
const playerRoutes = require('./src/routes/playerRoutes');
const connectionRoutes = require('./src/routes/connectionRoutes');
const communityRoutes = require('./src/routes/communityRoutes');
const messageRoutes = require('./src/routes/messageRoutes');
const matchmakingRoutes = require('./src/routes/matchmakingRoutes');
const matchRoutes = require('./src/routes/matchRoutes');
const notificationRoutes = require('./src/routes/notificationRoutes');

// Registar rotas na aplicação
app.use('/api/users', userRoutes);
app.use('/api/stores', storeRoutes);
app.use('/api/tournaments', tournamentRoutes);
app.use('/api/players', playerRoutes);
app.use('/api/connections', connectionRoutes);
app.use('/api/communities', communityRoutes);
app.use('/api/messages', messageRoutes);
app.use('/api/matchmaking', matchmakingRoutes);
app.use('/api/matches', matchRoutes);
app.use('/api/notifications', notificationRoutes);

// Rota de teste básica para verificar se o servidor está vivo
app.get('/', (req, res) => {
  res.json({ message: 'TCMatcher API is up and running!' });
});

// Fecha, a cada 5 minutos, as partidas cujo prazo de 24 h para o resultado já passou
// (também é feito sempre que alguém abre as suas partidas).
const { resolveExpiredReports } = require('./src/controllers/matchController');
setInterval(() => {
  resolveExpiredReports().catch((error) =>
    console.error('Error closing result deadlines:', error.message)
  );
}, 5 * 60 * 1000);

app.listen(PORT, '0.0.0.0', () => {
  console.log(`Server running on port ${PORT} and reachable on the local network`);
});
