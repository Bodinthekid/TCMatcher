require('dotenv').config();
const express = require('express');
const cors = require('cors');
const path = require('path');

// Inicializar a aplicação Express
const app = express();
const PORT = process.env.PORT || 3000;

// Middlewares essenciais
app.use(express.json()); // Permite receber dados em formato JSON no body das requisições
app.use(cors());         // Permite requisições do frontend (Flutter)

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


// Rota de teste básica para verificar se o servidor está vivo
app.get('/', (req, res) => {
    res.json({ message: 'API do TCMatcher a funcionar com sucesso! 🚀' });
});

// Arrancar o servidor na porta definida no .env ou 3000 por defeito
// O parâmetro '0.0.0.0' abre o servidor para aceitar conexões de outros dispositivos na mesma rede Wi-Fi
app.listen(PORT, '0.0.0.0', () => {
    console.log(`Servidor a correr na porta ${PORT} e acessível na rede local 🚀`);
});