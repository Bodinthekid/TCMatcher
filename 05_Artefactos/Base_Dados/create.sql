-- ============================================================================
-- PROJETO: TCMatcher - Modelo Entidade-Relação (ERM-II)
-- UC: Bases de Dados
-- BASE DE DADOS: tcmatcher_db
-- MOTOR DE ARMAZENAMENTO: InnoDB (Suporte para transações e Foreign Keys)
-- CODIFICAÇÃO: UTF-8 (utf8mb4) para suporte a múltiplos carateres e emojis
-- NOTA: sem ENUMs. Os valores fixos vivem em tabelas de referência (lookup)
--       com ids explícitos, iguais em todos os ambientes.
--
-- VERSÃO: 2.5
--   2.0  matchmaking (partidas 1x1/multiplayer, formatos), chat da mesa
--   2.1  notificações, estilos de jogo, presença/estilo em player_locations,
--        estatísticas semanais no perfil, fim e classificação de torneios,
--        comentário nas avaliações (estrelas 0-5), índices das DMs
--   2.2  abandonar partida (desistência = derrota; nº de abandonos no perfil)
--   2.4  perfil real das lojas (bio, banner, site, mesas, ligação ao Google
--        Maps), avaliações de lojas (store_ratings)
--   2.5  especialização ERM users -> players / stores corrigida:
--        player_profiles passa a players; nas subclasses a PK é user_id
--        (= PK da superclasse); a disjunção é garantida pelo tipo de conta
--        (FK composta (user_id, account_type_id)); is_visible e
--        visibility_radius_km passam de users para players; as relações
--        que só existem para jogadores/lojas apontam para a subclasse
-- USO:    só cria a estrutura (tabelas e índices), numa base de dados NOVA.
--         Os dados de referência (tipos, estados, jogos, formatos) estão em
--         seed.sql, que se corre a seguir. Ver README.md na pasta 05_Artefactos.
-- ============================================================================

CREATE DATABASE IF NOT EXISTS tcmatcher_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE tcmatcher_db;

-- ----------------------------------------------------------------------------
-- 0. TABELAS DE REFERÊNCIA (substituem os ENUMs)
-- ----------------------------------------------------------------------------

-- 0.1 Tipos de conta
CREATE TABLE IF NOT EXISTS account_types (
    id TINYINT UNSIGNED PRIMARY KEY,
    code VARCHAR(20) NOT NULL UNIQUE,
    name VARCHAR(50) NOT NULL
) ENGINE=InnoDB;

-- 0.2 Níveis de experiência (o matchmaking usa COMPETITIVE vs. o resto = casual)
CREATE TABLE IF NOT EXISTS experience_levels (
    id TINYINT UNSIGNED PRIMARY KEY,
    code VARCHAR(20) NOT NULL UNIQUE,
    name VARCHAR(50) NOT NULL
) ENGINE=InnoDB;

-- 0.3 Tipos de torneio (requires_store: só contas STORE podem criar este tipo)
CREATE TABLE IF NOT EXISTS tournament_types (
    id TINYINT UNSIGNED PRIMARY KEY,
    code VARCHAR(20) NOT NULL UNIQUE,
    name VARCHAR(50) NOT NULL,
    requires_store TINYINT(1) NOT NULL DEFAULT 0
) ENGINE=InnoDB;

-- 0.4 Estados de conexão
CREATE TABLE IF NOT EXISTS connection_statuses (
    id TINYINT UNSIGNED PRIMARY KEY,
    code VARCHAR(20) NOT NULL UNIQUE,
    name VARCHAR(50) NOT NULL
) ENGINE=InnoDB;

-- 0.5 Estados de presença do jogador (1 = ONLINE, 2 = AVAILABLE_TO_PLAY, 3 = OFFLINE)
CREATE TABLE IF NOT EXISTS presence_statuses (
    id TINYINT UNSIGNED PRIMARY KEY,
    code VARCHAR(25) NOT NULL UNIQUE,
    name VARCHAR(50) NOT NULL
) ENGINE=InnoDB;

-- 0.6 Tipos de notificação
CREATE TABLE IF NOT EXISTS notification_types (
    id TINYINT UNSIGNED PRIMARY KEY,
    code VARCHAR(20) NOT NULL UNIQUE,
    name VARCHAR(50) NOT NULL
) ENGINE=InnoDB;

-- 0.7 Estilos de jogo para matchmaking
CREATE TABLE IF NOT EXISTS play_styles (
    id TINYINT UNSIGNED PRIMARY KEY,
    code VARCHAR(20) NOT NULL UNIQUE,
    name VARCHAR(50) NOT NULL
) ENGINE=InnoDB;

-- ----------------------------------------------------------------------------
-- 1. ENTIDADE BASE / SUPERCLASSE: users
--
--    Especialização (ERM):  users  ──(d)──┬── players  (account_type_id = 1)
--                                          └── stores   (account_type_id = 2)
--    · Disjunta: cada utilizador é de um só tipo. O atributo discriminante é
--      account_type_id; cada subclasse guarda uma cópia fixa dele (coluna
--      gerada) e liga-se à superclasse pela FK composta
--      (user_id, account_type_id) -> users(id, account_type_id). Assim um
--      jogador nunca pode ter linha em stores (nem o contrário) e não se pode
--      mudar o tipo de uma conta que já tem linha numa subclasse.
--    · Parcial: os administradores (account_type_id = 3) não têm subclasse.
--      Jogadores e lojas têm sempre a sua linha (criada no registo).
--    · Aqui ficam só os atributos comuns a todos os utilizadores.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    username VARCHAR(50) NULL UNIQUE,
    email VARCHAR(150) NOT NULL UNIQUE,
    avatar_url VARCHAR(255) NULL,
    password VARCHAR(255) NOT NULL,
    account_type_id TINYINT UNSIGNED NOT NULL DEFAULT 1,  -- discriminante: 1 = PLAYER, 2 = STORE, 3 = ADMIN
    latitude DECIMAL(10, 8) NULL,                         -- jogador: zona; loja: morada no mapa
    longitude DECIMAL(11, 8) NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_users_id_type UNIQUE (id, account_type_id),  -- alvo das FKs das subclasses
    FOREIGN KEY (account_type_id) REFERENCES account_types(id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ----------------------------------------------------------------------------
-- 2. ENTIDADE PROMOVIDA: tcg_games
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS tcg_games (
    id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT NULL
) ENGINE=InnoDB;

-- ----------------------------------------------------------------------------
-- 3. SUBCLASSE 1: players (especialização de users com account_type_id = 1)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS players (
    user_id INT NOT NULL PRIMARY KEY,                         -- = users.id (herda a PK)
    account_type_id TINYINT UNSIGNED AS (1) STORED NOT NULL,  -- discriminante fixo: PLAYER
    experience_level_id TINYINT UNSIGNED NOT NULL DEFAULT 2,  -- 2 = CASUAL
    presence_status_id TINYINT UNSIGNED NOT NULL DEFAULT 2,   -- 2 = AVAILABLE_TO_PLAY
    bio TEXT NULL,
    is_visible TINYINT(1) NOT NULL DEFAULT 1,                 -- aparece a jogadores/lojas por perto
    visibility_radius_km DECIMAL(5, 2) NOT NULL DEFAULT 5.00,
    weekly_matches_count INT UNSIGNED NOT NULL DEFAULT 0,
    weekly_wins_count INT UNSIGNED NOT NULL DEFAULT 0,
    weekly_win_rate TINYINT UNSIGNED NOT NULL DEFAULT 0,
    stats_week_start DATE NULL,
    CONSTRAINT fk_players_user FOREIGN KEY (user_id, account_type_id)
        REFERENCES users(id, account_type_id)
        ON DELETE CASCADE ON UPDATE RESTRICT,
    FOREIGN KEY (experience_level_id) REFERENCES experience_levels(id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (presence_status_id) REFERENCES presence_statuses(id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ----------------------------------------------------------------------------
-- 4. LIGAÇÃO N:M: player_games
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS player_games (
    user_id INT NOT NULL,
    game_id INT NOT NULL,
    PRIMARY KEY (user_id, game_id),
    FOREIGN KEY (user_id) REFERENCES players(user_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (game_id) REFERENCES tcg_games(id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ----------------------------------------------------------------------------
-- 5. ENTIDADE DO MAPA (OSM): stores_map
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS stores_map (
    id VARCHAR(100) PRIMARY KEY,             -- Ex: "node/12345678"
    country VARCHAR(50) NOT NULL,
    element_type VARCHAR(20),
    name VARCHAR(255) NOT NULL,
    city VARCHAR(100),
    address VARCHAR(255),
    postal_code VARCHAR(20),
    phone VARCHAR(50),
    website VARCHAR(255),
    opening_hours VARCHAR(255),
    lat DECIMAL(10, 8) NOT NULL,
    lon DECIMAL(11, 8) NOT NULL
) ENGINE=InnoDB;

CREATE INDEX idx_stores_country ON stores_map(country);

-- ----------------------------------------------------------------------------
-- 6. SUBCLASSE 2: stores (especialização de users com account_type_id = 2)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS stores (
    user_id INT NOT NULL PRIMARY KEY,                         -- = users.id (herda a PK)
    account_type_id TINYINT UNSIGNED AS (2) STORED NOT NULL,  -- discriminante fixo: STORE
    store_map_id VARCHAR(100) NULL,
    store_name VARCHAR(150) NOT NULL,
    address VARCHAR(255) NOT NULL,
    phone VARCHAR(20) NULL,
    opening_hours VARCHAR(100) NULL,
    bio VARCHAR(500) NULL,
    banner_url VARCHAR(255) NULL,
    website VARCHAR(255) NULL,
    tables_count SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    google_place_id VARCHAR(255) NULL UNIQUE,  -- loja do Google Maps reivindicada
    status VARCHAR(50) DEFAULT 'pending',      -- 'pending' | 'approved' | 'rejected'
    CONSTRAINT fk_stores_user FOREIGN KEY (user_id, account_type_id)
        REFERENCES users(id, account_type_id)
        ON DELETE CASCADE ON UPDATE RESTRICT,
    FOREIGN KEY (store_map_id) REFERENCES stores_map(id)
        ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE INDEX idx_stores_map_id ON stores(store_map_id);

-- ----------------------------------------------------------------------------
-- 7. ENTIDADE: tournaments
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS tournaments (
    id INT AUTO_INCREMENT PRIMARY KEY,
    organizer_id INT NOT NULL,
    type_id TINYINT UNSIGNED NOT NULL,
    game_id INT NOT NULL,
    title VARCHAR(150) NOT NULL,
    description TEXT NULL,
    location_name VARCHAR(150) NULL,        -- local do torneio (casuais)
    latitude DECIMAL(10, 8) NULL,
    longitude DECIMAL(11, 8) NULL,
    start_time DATETIME NOT NULL,
    end_time DATETIME NULL,
    max_slots INT DEFAULT 16,
    entry_fee DECIMAL(8, 2) DEFAULT 0.00,
    is_private TINYINT(1) DEFAULT 0,
    status VARCHAR(20) NOT NULL DEFAULT 'OPEN',              -- 'OPEN' ou 'FINISHED'
    finished_at DATETIME NULL,
    invite_token VARCHAR(64) UNIQUE NULL,
    FOREIGN KEY (organizer_id) REFERENCES users(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (type_id) REFERENCES tournament_types(id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (game_id) REFERENCES tcg_games(id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE INDEX idx_tournaments_type ON tournaments(type_id);
CREATE INDEX idx_tournaments_start ON tournaments(start_time);

-- ----------------------------------------------------------------------------
-- 8. LIGAÇÃO N:M: tournament_registrations
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS tournament_registrations (
    id INT AUTO_INCREMENT PRIMARY KEY,
    tournament_id INT NOT NULL,
    user_id INT NOT NULL,
    registered_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    is_checked_in TINYINT(1) DEFAULT 0,
    CONSTRAINT uq_tournament_user UNIQUE (tournament_id, user_id),
    FOREIGN KEY (tournament_id) REFERENCES tournaments(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (user_id) REFERENCES players(user_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ----------------------------------------------------------------------------
-- 8.1. TABELA DE PARTICIPANTES (Utilizada pelo backend para o Join)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS tournament_participants (
    id INT AUTO_INCREMENT PRIMARY KEY,
    tournament_id INT NOT NULL,
    user_id INT NOT NULL,
    placement INT UNSIGNED NULL,                             -- 1 = 1º lugar, 2 = 2º lugar, etc.
    joined_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT unique_participation UNIQUE (tournament_id, user_id),
    FOREIGN KEY (tournament_id) REFERENCES tournaments(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (user_id) REFERENCES players(user_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ----------------------------------------------------------------------------
-- 8.2 AVALIAÇÕES DE LOJAS (1 por jogador e loja; só quem jogou lá um torneio)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS store_ratings (
    id INT AUTO_INCREMENT PRIMARY KEY,
    store_user_id INT NOT NULL,              -- loja avaliada (stores.user_id)
    rater_id INT NOT NULL,                   -- jogador que avalia (players.user_id)
    tournament_id INT NULL,                  -- torneio que deu direito a avaliar
    stars TINYINT UNSIGNED NOT NULL,
    comment VARCHAR(300) NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT uq_store_rating UNIQUE (store_user_id, rater_id),
    CONSTRAINT chk_store_rating_stars CHECK (stars BETWEEN 0 AND 5),
    FOREIGN KEY (store_user_id) REFERENCES stores(user_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (rater_id) REFERENCES players(user_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (tournament_id) REFERENCES tournaments(id)
        ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE INDEX idx_store_ratings_store ON store_ratings(store_user_id, created_at);

-- ----------------------------------------------------------------------------
-- 9. MATCHMAKING: partidas 1x1 e multiplayer
-- ----------------------------------------------------------------------------

-- 9.1 Estados de uma partida
CREATE TABLE IF NOT EXISTS match_statuses (
    id TINYINT UNSIGNED PRIMARY KEY,
    code VARCHAR(25) NOT NULL UNIQUE,
    name VARCHAR(50) NOT NULL
) ENGINE=InnoDB;

-- 9.2 Estado de cada jogador dentro de uma partida
CREATE TABLE IF NOT EXISTS match_participant_statuses (
    id TINYINT UNSIGNED PRIMARY KEY,
    code VARCHAR(20) NOT NULL UNIQUE,
    name VARCHAR(50) NOT NULL
) ENGINE=InnoDB;

-- 9.3 Como a partida foi criada
CREATE TABLE IF NOT EXISTS match_origins (
    id TINYINT UNSIGNED PRIMARY KEY,
    code VARCHAR(20) NOT NULL UNIQUE,
    name VARCHAR(50) NOT NULL
) ENGINE=InnoDB;

-- 9.4 Resultado final de cada jogador
CREATE TABLE IF NOT EXISTS match_results (
    id TINYINT UNSIGNED PRIMARY KEY,
    code VARCHAR(10) NOT NULL UNIQUE,
    name VARCHAR(30) NOT NULL
) ENGINE=InnoDB;

-- 9.5 Formatos de cada jogo (define o nº de jogadores por partida)
CREATE TABLE IF NOT EXISTS game_formats (
    id INT PRIMARY KEY,
    game_id INT NOT NULL,
    code VARCHAR(30) NOT NULL,
    name VARCHAR(60) NOT NULL,
    min_players TINYINT UNSIGNED NOT NULL DEFAULT 2,
    max_players TINYINT UNSIGNED NOT NULL DEFAULT 2,
    CONSTRAINT uq_game_format UNIQUE (game_id, code),
    CONSTRAINT chk_format_players CHECK (min_players >= 2 AND max_players >= min_players),
    FOREIGN KEY (game_id) REFERENCES tcg_games(id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 9.6 Partidas (1x1 ou multiplayer: os jogadores ficam em match_participants)
CREATE TABLE IF NOT EXISTS matches (
    id INT AUTO_INCREMENT PRIMARY KEY,
    game_id INT NOT NULL,
    format_id INT NOT NULL,
    status_id TINYINT UNSIGNED NOT NULL DEFAULT 1,          -- 1 = PENDING
    origin_id TINYINT UNSIGNED NOT NULL DEFAULT 1,          -- 1 = CHALLENGE
    created_by INT NOT NULL,
    is_competitive TINYINT(1) NOT NULL DEFAULT 0,
    suggested_store_id VARCHAR(100) NULL,                   -- loja OSM sugerida
    rematch_of_id INT NULL,
    winner_id INT NULL,
    is_draw TINYINT(1) NOT NULL DEFAULT 0,
    counts_for_stats TINYINT(1) NOT NULL DEFAULT 1,         -- 0 = bloqueada pelo anti-fraude
    join_token_hash CHAR(64) NULL,                          -- QR code (SHA-256 do token)
    join_token_expires_at DATETIME NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    invite_expires_at DATETIME NULL,
    started_at DATETIME NULL,
    finished_at DATETIME NULL,
    report_deadline_at DATETIME NULL,                       -- finished_at + 24 h
    resolved_at DATETIME NULL,
    FOREIGN KEY (game_id) REFERENCES tcg_games(id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (format_id) REFERENCES game_formats(id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (status_id) REFERENCES match_statuses(id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (origin_id) REFERENCES match_origins(id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (created_by) REFERENCES players(user_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (suggested_store_id) REFERENCES stores_map(id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    FOREIGN KEY (rematch_of_id) REFERENCES matches(id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    FOREIGN KEY (winner_id) REFERENCES players(user_id)
        ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE INDEX idx_matches_status ON matches(status_id);
CREATE INDEX idx_matches_deadline ON matches(status_id, report_deadline_at);
CREATE UNIQUE INDEX uq_matches_join_token ON matches(join_token_hash);

-- 9.7 Jogadores de cada partida e o resultado que cada um reportou
CREATE TABLE IF NOT EXISTS match_participants (
    match_id INT NOT NULL,
    user_id INT NOT NULL,
    status_id TINYINT UNSIGNED NOT NULL DEFAULT 1,          -- 1 = INVITED
    joined_at DATETIME NULL,
    abandoned_at DATETIME NULL,                             -- desistência (conta como derrota)
    reported_winner_id INT NULL,                            -- quem o jogador diz que ganhou
    reported_draw TINYINT(1) NOT NULL DEFAULT 0,            -- ou empate
    reported_at DATETIME NULL,
    result_id TINYINT UNSIGNED NULL,                        -- resultado final (após consenso)
    PRIMARY KEY (match_id, user_id),
    FOREIGN KEY (match_id) REFERENCES matches(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (user_id) REFERENCES players(user_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (status_id) REFERENCES match_participant_statuses(id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (reported_winner_id) REFERENCES players(user_id)
        ON DELETE SET NULL ON UPDATE CASCADE,
    FOREIGN KEY (result_id) REFERENCES match_results(id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE INDEX idx_match_participants_user ON match_participants(user_id, status_id);

-- 9.8 Avaliação de sportsmanship (1 a 5 estrelas) entre jogadores da mesma partida
CREATE TABLE IF NOT EXISTS match_ratings (
    match_id INT NOT NULL,
    rater_id INT NOT NULL,
    rated_id INT NOT NULL,
    stars TINYINT UNSIGNED NOT NULL,
    comment VARCHAR(300) NULL,
    created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (match_id, rater_id, rated_id),
    CONSTRAINT chk_rating_stars CHECK (stars BETWEEN 0 AND 5),
    -- (rater_id <> rated_id é validado no backend: o MySQL 8 não aceita CHECK
    --  em colunas com ON DELETE/UPDATE CASCADE)
    FOREIGN KEY (match_id) REFERENCES matches(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (rater_id) REFERENCES players(user_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (rated_id) REFERENCES players(user_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE INDEX idx_match_ratings_rated ON match_ratings(rated_id);

-- 9.9 Chat de grupo de uma partida multiplayer (ex.: mesa de Commander)
CREATE TABLE IF NOT EXISTS match_messages (
    id INT AUTO_INCREMENT PRIMARY KEY,
    match_id INT NOT NULL,
    sender_id INT NOT NULL,
    content TEXT NOT NULL,
    sent_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (match_id) REFERENCES matches(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (sender_id) REFERENCES players(user_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE INDEX idx_match_messages_match ON match_messages(match_id, id);

-- ----------------------------------------------------------------------------
-- 10. AUTO-RELACIONAMENTO: chat_messages
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS chat_messages (
    id INT AUTO_INCREMENT PRIMARY KEY,
    sender_id INT NOT NULL,
    receiver_id INT NOT NULL,
    content TEXT NOT NULL,
    sent_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    is_read TINYINT(1) DEFAULT 0,
    FOREIGN KEY (sender_id) REFERENCES users(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (receiver_id) REFERENCES users(id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE INDEX idx_chat_messages_pair ON chat_messages(sender_id, receiver_id, sent_at);
CREATE INDEX idx_chat_messages_unread ON chat_messages(receiver_id, is_read);

-- ----------------------------------------------------------------------------
-- 11. TABELA DE LOCALIZAÇÃO DO JOGADOR: player_locations
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS player_locations (
    user_id INT PRIMARY KEY,
    lat DOUBLE PRECISION NOT NULL,           -- sempre aproximada, nunca exata
    lon DOUBLE PRECISION NOT NULL,           -- sempre aproximada, nunca exata
    game VARCHAR(30) NULL,
    presence_mode VARCHAR(30) NOT NULL DEFAULT 'available_to_play',
    play_style_id TINYINT UNSIGNED NOT NULL DEFAULT 3,  -- 3 = ANY
    is_ready TINYINT(1) NOT NULL DEFAULT 1,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES players(user_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_player_locations_play_style FOREIGN KEY (play_style_id) REFERENCES play_styles(id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE INDEX idx_player_locations_updated ON player_locations(updated_at);

-- ----------------------------------------------------------------------------
-- 12. AUTO-RELACIONAMENTO / CONEXÕES: user_connections
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS user_connections (
    id INT AUTO_INCREMENT PRIMARY KEY,
    requester_id INT NOT NULL,
    addressee_id INT NOT NULL,
    status_id TINYINT UNSIGNED NOT NULL DEFAULT 1,  -- 1 = PENDING
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    -- (requester_id <> addressee_id é validado no backend: o MySQL 8 não aceita CHECK
    --  em colunas com ON DELETE/UPDATE CASCADE - erro 3823)
    FOREIGN KEY (requester_id) REFERENCES users(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (addressee_id) REFERENCES users(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (status_id) REFERENCES connection_statuses(id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE INDEX idx_user_connections_requester ON user_connections(requester_id, status_id);
CREATE INDEX idx_user_connections_addressee ON user_connections(addressee_id, status_id);

-- ----------------------------------------------------------------------------
-- 13. ENTIDADE: notifications
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS notifications (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    type_id TINYINT UNSIGNED NOT NULL DEFAULT 1,  -- 1 = GENERAL
    title VARCHAR(150) NOT NULL,
    subtitle VARCHAR(255) NOT NULL,
    action_type VARCHAR(40) NULL,
    reference_id INT NULL,
    is_read TINYINT(1) NOT NULL DEFAULT 0,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (type_id) REFERENCES notification_types(id)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE INDEX idx_notifications_user_created ON notifications(user_id, created_at);

-- ----------------------------------------------------------------------------
-- 14. COMUNIDADES (criadas por qualquer utilizador autenticado: PLAYER ou STORE)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS communities (
    id INT AUTO_INCREMENT PRIMARY KEY,
    owner_id INT NOT NULL,
    name VARCHAR(120) NOT NULL,
    description TEXT NULL,
    icon_url VARCHAR(255) NULL,              -- URL ou caminho da imagem/ícone da comunidade
    game_id INT NULL,
    is_private TINYINT(1) NOT NULL DEFAULT 0,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (owner_id) REFERENCES users(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (game_id) REFERENCES tcg_games(id)
        ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE INDEX idx_communities_owner ON communities(owner_id);
CREATE INDEX idx_communities_game ON communities(game_id);

-- ----------------------------------------------------------------------------
-- 15. MEMBROS DA COMUNIDADE
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS community_members (
    id INT AUTO_INCREMENT PRIMARY KEY,
    community_id INT NOT NULL,
    user_id INT NOT NULL,
    role VARCHAR(20) NOT NULL DEFAULT 'MEMBER', -- 'OWNER' ou 'MEMBER'
    joined_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_community_member UNIQUE (community_id, user_id),
    FOREIGN KEY (community_id) REFERENCES communities(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE INDEX idx_cm_user ON community_members(user_id);

-- ----------------------------------------------------------------------------
-- 15.1. PEDIDOS DE ENTRADA EM COMUNIDADES PRIVADAS (aprovação do criador)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS community_join_requests (
    id INT AUTO_INCREMENT PRIMARY KEY,
    community_id INT NOT NULL,
    user_id INT NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'PENDING', -- 'PENDING', 'APPROVED', 'REJECTED'
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT uq_community_join_request UNIQUE (community_id, user_id),
    FOREIGN KEY (community_id) REFERENCES communities(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE INDEX idx_cjr_community_status ON community_join_requests(community_id, status);
CREATE INDEX idx_cjr_user ON community_join_requests(user_id);

-- ----------------------------------------------------------------------------
-- 16. CANAIS DA COMUNIDADE
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS community_channels (
    id INT AUTO_INCREMENT PRIMARY KEY,
    community_id INT NOT NULL,
    name VARCHAR(80) NOT NULL,
    category VARCHAR(80) NOT NULL DEFAULT 'General',
    created_by INT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (community_id) REFERENCES communities(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (created_by) REFERENCES users(id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE INDEX idx_cc_community ON community_channels(community_id);

-- ----------------------------------------------------------------------------
-- 17. MENSAGENS DE CANAL
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS community_channel_messages (
    id INT AUTO_INCREMENT PRIMARY KEY,
    channel_id INT NOT NULL,
    sender_id INT NOT NULL,
    content TEXT NOT NULL,
    sent_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (channel_id) REFERENCES community_channels(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (sender_id) REFERENCES users(id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

CREATE INDEX idx_ccm_channel_sent ON community_channel_messages(channel_id, sent_at);

-- ----------------------------------------------------------------------------
-- 18. LEITURAS DE CANAL (última mensagem lida por utilizador, para não lidas)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS community_channel_reads (
    channel_id INT NOT NULL,
    user_id INT NOT NULL,
    last_read_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (channel_id, user_id),
    FOREIGN KEY (channel_id) REFERENCES community_channels(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;
