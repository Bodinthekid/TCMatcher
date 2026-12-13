-- ============================================================================
-- PROJETO: TCMatcher - Atualizar uma base de dados que JÁ EXISTE
-- BASE DE DADOS: tcmatcher_db
--
-- O create.sql só se aplica a bases de dados novas. Quando alguém muda a
-- estrutura no create.sql, quem já tem a base de dados criada corre ESTE
-- ficheiro e depois o seed.sql:
--
--   mysql -u <user> -p < Base_Dados/upgrade.sql
--   mysql -u <user> -p < Base_Dados/seed.sql
--
-- Pode correr-se várias vezes: cada passo só é aplicado se ainda faltar.
-- Não apaga dados.
--
-- REGRA PARA O GRUPO: sempre que mudarem uma tabela no create.sql,
-- acrescentem aqui o passo equivalente (ADD COLUMN / ADD INDEX / tabela nova).
-- ============================================================================

USE tcmatcher_db;

-- ----------------------------------------------------------------------------
-- Procedimentos auxiliares (só fazem a alteração se ela ainda não existir)
-- ----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS tcm_add_column;
DROP PROCEDURE IF EXISTS tcm_add_index;
DROP PROCEDURE IF EXISTS tcm_add_fk;
DROP PROCEDURE IF EXISTS tcm_replace_check;

DELIMITER $$

CREATE PROCEDURE tcm_add_column(IN p_table VARCHAR(64), IN p_column VARCHAR(64), IN p_definition TEXT)
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = p_table AND COLUMN_NAME = p_column
  ) THEN
    SET @sql = CONCAT('ALTER TABLE `', p_table, '` ADD COLUMN `', p_column, '` ', p_definition);
    PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
  END IF;
END$$

CREATE PROCEDURE tcm_add_index(IN p_table VARCHAR(64), IN p_index VARCHAR(64), IN p_columns TEXT)
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = p_table AND INDEX_NAME = p_index
  ) THEN
    SET @sql = CONCAT('CREATE INDEX `', p_index, '` ON `', p_table, '` (', p_columns, ')');
    PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
  END IF;
END$$

CREATE PROCEDURE tcm_add_fk(IN p_table VARCHAR(64), IN p_name VARCHAR(64), IN p_definition TEXT)
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.TABLE_CONSTRAINTS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = p_table
      AND CONSTRAINT_NAME = p_name AND CONSTRAINT_TYPE = 'FOREIGN KEY'
  ) THEN
    SET @sql = CONCAT('ALTER TABLE `', p_table, '` ADD CONSTRAINT `', p_name, '` ', p_definition);
    PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
  END IF;
END$$

-- Troca uma regra CHECK (apaga a antiga, se existir, e cria a nova)
CREATE PROCEDURE tcm_replace_check(IN p_table VARCHAR(64), IN p_name VARCHAR(64), IN p_expression TEXT)
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.TABLE_CONSTRAINTS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = p_table
      AND CONSTRAINT_NAME = p_name AND CONSTRAINT_TYPE = 'CHECK'
  ) THEN
    SET @sql = CONCAT('ALTER TABLE `', p_table, '` DROP CONSTRAINT `', p_name, '`');
    PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
  END IF;
  SET @sql = CONCAT('ALTER TABLE `', p_table, '` ADD CONSTRAINT `', p_name, '` CHECK (', p_expression, ')');
  PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
END$$

DELIMITER ;

-- ----------------------------------------------------------------------------
-- 1. Tabelas de referência novas (+ os valores de que as colunas novas dependem)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS notification_types (
    id TINYINT UNSIGNED PRIMARY KEY,
    code VARCHAR(20) NOT NULL UNIQUE,
    name VARCHAR(50) NOT NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS play_styles (
    id TINYINT UNSIGNED PRIMARY KEY,
    code VARCHAR(20) NOT NULL UNIQUE,
    name VARCHAR(50) NOT NULL
) ENGINE=InnoDB;

-- Precisos já aqui: as colunas novas usam estes ids por omissão (o seed.sql repete-os sem duplicar)
INSERT IGNORE INTO notification_types (id, code, name) VALUES (1, 'GENERAL', 'Geral');
INSERT IGNORE INTO play_styles (id, code, name) VALUES
    (1, 'CASUAL', 'Casual'), (2, 'COMPETITIVE', 'Competitivo'), (3, 'ANY', 'Qualquer');

-- ----------------------------------------------------------------------------
-- 2. player_profiles: estatísticas semanais
-- ----------------------------------------------------------------------------
CALL tcm_add_column('player_profiles', 'weekly_matches_count', 'INT UNSIGNED NOT NULL DEFAULT 0 AFTER bio');
CALL tcm_add_column('player_profiles', 'weekly_wins_count',    'INT UNSIGNED NOT NULL DEFAULT 0 AFTER weekly_matches_count');
CALL tcm_add_column('player_profiles', 'weekly_win_rate',      'TINYINT UNSIGNED NOT NULL DEFAULT 0 AFTER weekly_wins_count');
CALL tcm_add_column('player_profiles', 'stats_week_start',     'DATE NULL AFTER weekly_win_rate');

-- ----------------------------------------------------------------------------
-- 3. tournaments / tournament_participants: fim do torneio e classificação
-- ----------------------------------------------------------------------------
CALL tcm_add_column('tournaments', 'status',      "VARCHAR(20) NOT NULL DEFAULT 'OPEN' AFTER is_private");
CALL tcm_add_column('tournaments', 'finished_at', 'DATETIME NULL AFTER status');
CALL tcm_add_column('tournament_participants', 'placement', 'INT UNSIGNED NULL AFTER user_id');

-- ----------------------------------------------------------------------------
-- 4. match_ratings: comentário e estrelas de 0 a 5
-- ----------------------------------------------------------------------------
CALL tcm_add_column('match_ratings', 'comment', 'VARCHAR(300) NULL AFTER stars');
CALL tcm_replace_check('match_ratings', 'chk_rating_stars', 'stars BETWEEN 0 AND 5');

-- ----------------------------------------------------------------------------
-- 5. chat_messages: índices para conversas e não lidas
-- ----------------------------------------------------------------------------
CALL tcm_add_index('chat_messages', 'idx_chat_messages_pair',   'sender_id, receiver_id, sent_at');
CALL tcm_add_index('chat_messages', 'idx_chat_messages_unread', 'receiver_id, is_read');

-- ----------------------------------------------------------------------------
-- 6. player_locations: modo de presença, estilo de jogo e "pronto para jogar"
-- ----------------------------------------------------------------------------
CALL tcm_add_column('player_locations', 'presence_mode', "VARCHAR(30) NOT NULL DEFAULT 'available_to_play' AFTER game");
CALL tcm_add_column('player_locations', 'play_style_id', 'TINYINT UNSIGNED NOT NULL DEFAULT 3 AFTER presence_mode');
CALL tcm_add_column('player_locations', 'is_ready',      'TINYINT(1) NOT NULL DEFAULT 1 AFTER play_style_id');
CALL tcm_add_fk('player_locations', 'fk_player_locations_play_style',
    'FOREIGN KEY (play_style_id) REFERENCES play_styles(id) ON DELETE RESTRICT ON UPDATE CASCADE');

-- ----------------------------------------------------------------------------
-- 7. notifications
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

CALL tcm_add_index('notifications', 'idx_notifications_user_created', 'user_id, created_at');

-- ----------------------------------------------------------------------------
-- 8. Abandonar partida (versão 2.2)
-- ----------------------------------------------------------------------------
INSERT IGNORE INTO match_participant_statuses (id, code, name) VALUES
    (5, 'ABANDONED', 'Abandonou (desistência)');
CALL tcm_add_column('match_participants', 'abandoned_at', 'DATETIME NULL AFTER joined_at');

-- ----------------------------------------------------------------------------
-- 9. Lojas: perfil real e avaliações (versão 2.4)
-- ----------------------------------------------------------------------------
CALL tcm_add_column('stores', 'bio',             'VARCHAR(500) NULL AFTER opening_hours');
CALL tcm_add_column('stores', 'banner_url',      'VARCHAR(255) NULL AFTER bio');
CALL tcm_add_column('stores', 'website',         'VARCHAR(255) NULL AFTER banner_url');
CALL tcm_add_column('stores', 'tables_count',    'SMALLINT UNSIGNED NOT NULL DEFAULT 0 AFTER website');
CALL tcm_add_column('stores', 'google_place_id', 'VARCHAR(255) NULL AFTER tables_count');
CALL tcm_add_index('stores', 'uq_stores_google_place', 'google_place_id');

CREATE TABLE IF NOT EXISTS store_ratings (
    id INT AUTO_INCREMENT PRIMARY KEY,
    store_user_id INT NOT NULL,
    rater_id INT NOT NULL,
    tournament_id INT NULL,
    stars TINYINT UNSIGNED NOT NULL,
    comment VARCHAR(300) NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT uq_store_rating UNIQUE (store_user_id, rater_id),
    CONSTRAINT chk_store_rating_stars CHECK (stars BETWEEN 0 AND 5),
    FOREIGN KEY (store_user_id) REFERENCES users(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (rater_id) REFERENCES users(id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (tournament_id) REFERENCES tournaments(id)
        ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

CALL tcm_add_index('store_ratings', 'idx_store_ratings_store', 'store_user_id, created_at');

-- ----------------------------------------------------------------------------
-- Limpeza dos procedimentos auxiliares
-- ----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS tcm_add_column;
DROP PROCEDURE IF EXISTS tcm_add_index;
DROP PROCEDURE IF EXISTS tcm_add_fk;
DROP PROCEDURE IF EXISTS tcm_replace_check;

SELECT 'Base de dados atualizada. Agora corre o seed.sql.' AS resultado;
