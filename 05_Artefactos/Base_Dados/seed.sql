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
    (1, 'PLAYER', 'Player'),
    (2, 'STORE',  'Store'),
    (3, 'ADMIN',  'Administrator');

-- 2. Níveis de experiência (o matchmaking trata COMPETITIVE como competitivo e o resto como casual)
INSERT IGNORE INTO experience_levels (id, code, name) VALUES
    (1, 'BEGINNER',    'Beginner'),
    (2, 'CASUAL',      'Casual'),
    (3, 'COMPETITIVE', 'Competitive');

-- 3. Tipos de torneio (requires_store: só contas STORE criam este tipo)
INSERT IGNORE INTO tournament_types (id, code, name, requires_store) VALUES
    (1, 'OFFICIAL', 'Official', 1),
    (2, 'CASUAL',   'Casual',  0);

-- 4. Estados de conexão
INSERT IGNORE INTO connection_statuses (id, code, name) VALUES
    (1, 'PENDING',  'Pending'),
    (2, 'ACCEPTED', 'Accepted'),
    (3, 'DECLINED', 'Declined');

-- 5. Estados de presença do jogador (alinhados com backend e Flutter)
INSERT IGNORE INTO presence_statuses (id, code, name) VALUES
    (1, 'ONLINE',            'Online'),
    (2, 'AVAILABLE_TO_PLAY', 'Available to Play'),
    (3, 'OFFLINE',           'Offline');

-- 6. Tipos de notificação
INSERT IGNORE INTO notification_types (id, code, name) VALUES
    (1, 'GENERAL',    'General'),
    (2, 'CONNECTION', 'Connection'),
    (3, 'MATCH',      'Match'),
    (4, 'TOURNAMENT', 'Tournament'),
    (5, 'REVIEW',     'Review');

-- 7. Estilos de jogo para matchmaking
INSERT IGNORE INTO play_styles (id, code, name) VALUES
    (1, 'CASUAL',      'Casual'),
    (2, 'COMPETITIVE', 'Competitive'),
    (3, 'ANY',         'Any');

-- 8. Jogos (os ids têm de coincidir com o app: Magic = 1, Pokémon = 2, One Piece = 3, Yu-Gi-Oh! = 4)
INSERT IGNORE INTO tcg_games (id, name, description) VALUES
    (1, 'Magic: The Gathering', 'The gathering trading card game'),
    (2, 'Pokémon',              'Pokémon TCG'),
    (3, 'One Piece',            'One Piece Card Game'),
    (4, 'Yu-Gi-Oh!',            'Yu-Gi-Oh! Trading Card Game');

-- 9. Estados de uma partida
INSERT IGNORE INTO match_statuses (id, code, name) VALUES
    (1, 'PENDING',          'Waiting for players'),
    (2, 'IN_PROGRESS',      'In progress'),
    (3, 'AWAITING_RESULTS', 'Awaiting results'),
    (4, 'CONFIRMED',        'Confirmed'),
    (5, 'DISPUTED',         'Disputed'),
    (6, 'UNCONFIRMED',      'Unconfirmed (deadline expired)'),
    (7, 'CANCELLED',        'Cancelled'),
    (8, 'EXPIRED',          'Expired (nobody accepted)');

-- 10. Estado de cada jogador dentro de uma partida
INSERT IGNORE INTO match_participant_statuses (id, code, name) VALUES
    (1, 'INVITED',  'Invited'),
    (2, 'ACCEPTED', 'Accepted'),
    (3, 'DECLINED', 'Declined'),
    (4, 'LEFT',     'Left'),
    (5, 'ABANDONED', 'Abandoned (forfeit)');

-- 11. Como a partida foi criada
INSERT IGNORE INTO match_origins (id, code, name) VALUES
    (1, 'CHALLENGE', 'Challenge from the available list'),
    (2, 'QR_CODE',   'QR code scan'),
    (3, 'SEARCH',    'Player search'),
    (4, 'REMATCH',   'Rematch');

-- 12. Resultado final de cada jogador
INSERT IGNORE INTO match_results (id, code, name) VALUES
    (1, 'WIN',  'Win'),
    (2, 'LOSS', 'Loss'),
    (3, 'DRAW', 'Draw');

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
