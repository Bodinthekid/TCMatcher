-- ============================================================================
-- PROJETO: TCMatcher - Dados de referência (seed)
-- BASE DE DADOS: tcmatcher_db
-- VERSÃO: 2.0
-- USO:    correr depois do create.sql:
--           mysql -u <user> -p < Base_Dados/create.sql
--           mysql -u <user> -p < Base_Dados/seed.sql
--         Usa INSERT IGNORE: pode correr-se de novo sem duplicar nem alterar
--         registos que já existem.
-- ============================================================================

USE tcmatcher_db;

-- 1. Tipos de conta
INSERT IGNORE INTO account_types (id, code, name) VALUES
    (1, 'PLAYER', 'Jogador'),
    (2, 'STORE',  'Loja'),
    (3, 'ADMIN',  'Administrador');

-- 2. Níveis de experiência (o matchmaking trata COMPETITIVE como competitivo e o resto como casual)
INSERT IGNORE INTO experience_levels (id, code, name) VALUES
    (1, 'BEGINNER',    'Iniciante'),
    (2, 'CASUAL',      'Casual'),
    (3, 'COMPETITIVE', 'Competitivo');

-- 3. Tipos de torneio (requires_store: só contas STORE criam este tipo)
INSERT IGNORE INTO tournament_types (id, code, name, requires_store) VALUES
    (1, 'OFFICIAL', 'Oficial', 1),
    (2, 'CASUAL',   'Casual',  0);

-- 4. Estados de conexão
INSERT IGNORE INTO connection_statuses (id, code, name) VALUES
    (1, 'PENDING',  'Pendente'),
    (2, 'ACCEPTED', 'Aceite'),
    (3, 'DECLINED', 'Recusado');

-- 5. Estados de presença do jogador (alinhados com backend e Flutter)
INSERT IGNORE INTO presence_statuses (id, code, name) VALUES
    (1, 'ONLINE',            'Online'),
    (2, 'AVAILABLE_TO_PLAY', 'Available to Play'),
    (3, 'OFFLINE',           'Offline');

-- 6. Tipos de notificação
INSERT IGNORE INTO notification_types (id, code, name) VALUES
    (1, 'GENERAL',    'Geral'),
    (2, 'CONNECTION', 'Conexão'),
    (3, 'MATCH',      'Partida'),
    (4, 'TOURNAMENT', 'Torneio'),
    (5, 'REVIEW',     'Avaliação');

-- 7. Estilos de jogo para matchmaking
INSERT IGNORE INTO play_styles (id, code, name) VALUES
    (1, 'CASUAL',      'Casual'),
    (2, 'COMPETITIVE', 'Competitivo'),
    (3, 'ANY',         'Qualquer');

-- 8. Jogos (os ids têm de coincidir com o app: Magic = 1, Pokémon = 2, One Piece = 3, Yu-Gi-Oh! = 4)
INSERT IGNORE INTO tcg_games (id, name, description) VALUES
    (1, 'Magic: The Gathering', 'The gathering trading card game'),
    (2, 'Pokémon',              'Pokémon TCG'),
    (3, 'One Piece',            'One Piece Card Game'),
    (4, 'Yu-Gi-Oh!',            'Yu-Gi-Oh! Trading Card Game');

-- 9. Estados de uma partida
INSERT IGNORE INTO match_statuses (id, code, name) VALUES
    (1, 'PENDING',          'À espera dos jogadores'),
    (2, 'IN_PROGRESS',      'Em andamento'),
    (3, 'AWAITING_RESULTS', 'À espera dos resultados'),
    (4, 'CONFIRMED',        'Confirmada'),
    (5, 'DISPUTED',         'Em disputa'),
    (6, 'UNCONFIRMED',      'Não confirmada (prazo expirado)'),
    (7, 'CANCELLED',        'Cancelada'),
    (8, 'EXPIRED',          'Expirada (ninguém aceitou)');

-- 10. Estado de cada jogador dentro de uma partida
INSERT IGNORE INTO match_participant_statuses (id, code, name) VALUES
    (1, 'INVITED',  'Convidado'),
    (2, 'ACCEPTED', 'Aceitou'),
    (3, 'DECLINED', 'Recusou'),
    (4, 'LEFT',     'Saiu'),
    (5, 'ABANDONED', 'Abandonou (desistência)');

-- 11. Como a partida foi criada
INSERT IGNORE INTO match_origins (id, code, name) VALUES
    (1, 'CHALLENGE', 'Desafio pela lista de disponíveis'),
    (2, 'QR_CODE',   'Leitura de QR code'),
    (3, 'SEARCH',    'Busca de jogadores'),
    (4, 'REMATCH',   'Revanche');

-- 12. Resultado final de cada jogador
INSERT IGNORE INTO match_results (id, code, name) VALUES
    (1, 'WIN',  'Vitória'),
    (2, 'LOSS', 'Derrota'),
    (3, 'DRAW', 'Empate');

-- 13. Formatos de cada jogo (define o nº de jogadores por partida)
INSERT IGNORE INTO game_formats (id, game_id, code, name, min_players, max_players) VALUES
    (1,  1, 'STANDARD',  'Standard',  2, 2),
    (2,  1, 'PIONEER',   'Pioneer',   2, 2),
    (3,  1, 'MODERN',    'Modern',    2, 2),
    (4,  1, 'PAUPER',    'Pauper',    2, 2),
    (5,  1, 'DRAFT',     'Draft',     2, 2),
    (6,  1, 'COMMANDER', 'Commander', 2, 6),
    (7,  2, 'STANDARD',  'Standard',  2, 2),
    (8,  2, 'EXPANDED',  'Expanded',  2, 2),
    (9,  3, 'STANDARD',  'Standard',  2, 2),
    (10, 4, 'ADVANCED',  'Advanced',  2, 2);
