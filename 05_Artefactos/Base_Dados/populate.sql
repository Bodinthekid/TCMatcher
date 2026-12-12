-- Dados de TESTE (opcional). Os jogos, formatos e restantes dados de
-- referência estão em seed.sql, que tem de ser corrido antes deste ficheiro.
USE tcmatcher_db;

-- 1. Desativar restrições temporariamente para limpar sem erros
SET FOREIGN_KEY_CHECKS = 0;

-- 2. Limpar dados antigos e reiniciar os IDs do Auto_Increment
TRUNCATE TABLE player_locations;
TRUNCATE TABLE player_games;
TRUNCATE TABLE player_profiles;
TRUNCATE TABLE stores;
TRUNCATE TABLE users;

-- 3. Reativar restrições
SET FOREIGN_KEY_CHECKS = 1;

-- 4. Inserir Utilizadores base (account_type_id: 1 = PLAYER | 2 = STORE)
INSERT INTO users (id, name, username, email, password, account_type_id, latitude, longitude) VALUES
-- Jogadores (PLAYER = 1)
(1, 'João Silva',      'joaosilva',      'joao.silva@email.com',      'password123', 1, 41.1579, -8.6291),
(2, 'Maria Santos',    'mariasantos',    'maria.santos@email.com',    'password123', 1, 41.1520, -8.6100),
(3, 'Carlos Ferreira', 'carlosferreira', 'carlos.ferreira@email.com', 'password123', 1, 38.7223, -9.1393),
(4, 'Ana Rodrigues',   'anarodrigues',   'ana.rodrigues@email.com',   'password123', 1, 38.7169, -9.1399),
(5, 'Diogo Costa',     'diogocosta',     'diogo.costa@email.com',     'password123', 1, 40.2033, -8.4103),
(6, 'Beatriz Lima',    'beatrizlima',    'beatriz.lima@email.com',    'password123', 1, 41.1496, -8.6109),

-- Lojas (STORE = 2)
(7, 'Arena TCG Porto',     'arenatcgporto',     'contacto@arenatcg.pt',    'password123', 2, 41.1496, -8.6110),
(8, 'Magic Center Lisboa', 'magiccenterlisboa', 'suporte@magiccenter.pt',  'password123', 2, 38.7100, -9.1400),
(9, 'Coimbra Card Haven',  'coimbracardhaven',  'geral@coimbracards.pt',   'password123', 2, 40.2110, -8.4290);

-- 5. Perfis iniciais dos jogadores de teste (experience_level_id: 2=CASUAL, 3=COMPETITIVE; presence_status_id: 1=ONLINE, 2=AVAILABLE_TO_PLAY)
INSERT INTO player_profiles (user_id, experience_level_id, presence_status_id, bio) VALUES
(1, 2, 2, 'Jogador de Commander e Standard no Porto.'),
(2, 3, 2, 'Focada em torneios de Pokémon TCG e Magic.'),
(3, 2, 2, 'Sempre disponível para mesas casuais em Lisboa.'),
(4, 3, 1, 'Jogadora competitiva de Yu-Gi-Oh! e One Piece.'),
(5, 1, 2, 'A começar no Magic e Pokémon em Coimbra.'),
(6, 2, 1, 'Colecionadora e jogadora de One Piece TCG.');

-- 6. Jogos favoritos dos jogadores de teste (1=Magic, 2=Pokémon, 3=One Piece, 4=Yu-Gi-Oh!)
INSERT INTO player_games (user_id, game_id) VALUES
(1, 1), (1, 4),
(2, 1), (2, 2),
(3, 1), (3, 3),
(4, 3), (4, 4),
(5, 1), (5, 2),
(6, 3), (6, 2);

-- 7. Inserir os dados comerciais das lojas associados diretamente por ID
INSERT INTO stores (user_id, store_name, address, phone, opening_hours, status) VALUES
(7, 'Arena TCG Porto',     'Rua de Camões, 123, Porto',         '+351 220 000 000', '10:00 - 19:00', 'approved'),
(8, 'Magic Center Lisboa', 'Avenida da Liberdade, 100, Lisboa', '+351 210 111 222', '09:30 - 20:00', 'approved'),
(9, 'Coimbra Card Haven',  'Praça da República, 45, Coimbra',   '+351 239 333 444', '10:00 - 18:30', 'approved');
