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
DROP PROCEDURE IF EXISTS tcm_drop_column;
DROP PROCEDURE IF EXISTS tcm_drop_index;
DROP PROCEDURE IF EXISTS tcm_add_unique;
DROP PROCEDURE IF EXISTS tcm_drop_fks_to;
DROP PROCEDURE IF EXISTS tcm_rename_table;
DROP PROCEDURE IF EXISTS tcm_subclass_pk;
DROP PROCEDURE IF EXISTS tcm_copy_visibility;
DROP PROCEDURE IF EXISTS tcm_point_fk;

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

CREATE PROCEDURE tcm_drop_column(IN p_table VARCHAR(64), IN p_column VARCHAR(64))
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = p_table AND COLUMN_NAME = p_column
  ) THEN
    SET @sql = CONCAT('ALTER TABLE `', p_table, '` DROP COLUMN `', p_column, '`');
    PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
  END IF;
END$$

CREATE PROCEDURE tcm_drop_index(IN p_table VARCHAR(64), IN p_index VARCHAR(64))
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.STATISTICS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = p_table AND INDEX_NAME = p_index
  ) THEN
    SET @sql = CONCAT('DROP INDEX `', p_index, '` ON `', p_table, '`');
    PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
  END IF;
END$$

CREATE PROCEDURE tcm_add_unique(IN p_table VARCHAR(64), IN p_name VARCHAR(64), IN p_columns TEXT)
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.TABLE_CONSTRAINTS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = p_table
      AND CONSTRAINT_NAME = p_name AND CONSTRAINT_TYPE = 'UNIQUE'
  ) THEN
    SET @sql = CONCAT('ALTER TABLE `', p_table, '` ADD CONSTRAINT `', p_name, '` UNIQUE (', p_columns, ')');
    PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
  END IF;
END$$

-- Apaga as FKs de p_table.p_column que apontam para p_ref_table (exceto p_keep)
CREATE PROCEDURE tcm_drop_fks_to(IN p_table VARCHAR(64), IN p_column VARCHAR(64),
                                 IN p_ref_table VARCHAR(64), IN p_keep VARCHAR(64))
BEGIN
  DECLARE v_fk VARCHAR(64);
  drop_loop: LOOP
    SET v_fk = NULL;
    SELECT CONSTRAINT_NAME INTO v_fk
      FROM information_schema.KEY_COLUMN_USAGE
     WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = p_table
       AND COLUMN_NAME = p_column AND REFERENCED_TABLE_NAME = p_ref_table
       AND CONSTRAINT_NAME <> p_keep
     LIMIT 1;
    IF v_fk IS NULL THEN LEAVE drop_loop; END IF;
    SET @sql = CONCAT('ALTER TABLE `', p_table, '` DROP FOREIGN KEY `', v_fk, '`');
    PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
  END LOOP;
END$$

CREATE PROCEDURE tcm_rename_table(IN p_old VARCHAR(64), IN p_new VARCHAR(64))
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.TABLES
             WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = p_old)
     AND NOT EXISTS (SELECT 1 FROM information_schema.TABLES
                     WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = p_new) THEN
    SET @sql = CONCAT('RENAME TABLE `', p_old, '` TO `', p_new, '`');
    PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
  END IF;
END$$

-- Subclasse: troca a PK "id" (auto_increment) por user_id (= PK de users)
CREATE PROCEDURE tcm_subclass_pk(IN p_table VARCHAR(64))
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = p_table AND COLUMN_NAME = 'id'
  ) THEN
    SET @sql = CONCAT('ALTER TABLE `', p_table, '` DROP COLUMN `id`, ADD PRIMARY KEY (`user_id`)');
    PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
  END IF;
END$$

-- Copia is_visible / visibility_radius_km de users para players (se ainda lá estiverem)
CREATE PROCEDURE tcm_copy_visibility()
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'users' AND COLUMN_NAME = 'is_visible'
  ) THEN
    SET @sql = 'UPDATE players p JOIN users u ON u.id = p.user_id
                   SET p.is_visible = COALESCE(u.is_visible, 1),
                       p.visibility_radius_km = COALESCE(u.visibility_radius_km, 5.00)';
    PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
  END IF;
END$$

-- Re-aponta p_table.p_column de users para p_new_ref (sem criar FKs duplicadas)
CREATE PROCEDURE tcm_point_fk(IN p_table VARCHAR(64), IN p_column VARCHAR(64),
                              IN p_new_ref VARCHAR(64), IN p_name VARCHAR(64), IN p_definition TEXT)
BEGIN
  CALL tcm_drop_fks_to(p_table, p_column, 'users', '');
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.KEY_COLUMN_USAGE
    WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = p_table
      AND COLUMN_NAME = p_column AND REFERENCED_TABLE_NAME = p_new_ref
  ) THEN
    SET @sql = CONCAT('ALTER TABLE `', p_table, '` ADD CONSTRAINT `', p_name, '` ', p_definition);
    PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
  END IF;
END$$

DELIMITER ;

-- ----------------------------------------------------------------------------
-- 0. player_profiles passa a chamar-se players (versão 2.5)
--    (feito já aqui porque os passos seguintes usam o nome novo)
-- ----------------------------------------------------------------------------
CALL tcm_rename_table('player_profiles', 'players');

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
INSERT IGNORE INTO notification_types (id, code, name) VALUES (1, 'GENERAL', 'General');
INSERT IGNORE INTO play_styles (id, code, name) VALUES
    (1, 'CASUAL', 'Casual'), (2, 'COMPETITIVE', 'Competitive'), (3, 'ANY', 'Any');

-- ----------------------------------------------------------------------------
-- 2. players: estatísticas semanais
-- ----------------------------------------------------------------------------
CALL tcm_add_column('players', 'weekly_matches_count', 'INT UNSIGNED NOT NULL DEFAULT 0 AFTER bio');
CALL tcm_add_column('players', 'weekly_wins_count',    'INT UNSIGNED NOT NULL DEFAULT 0 AFTER weekly_matches_count');
CALL tcm_add_column('players', 'weekly_win_rate',      'TINYINT UNSIGNED NOT NULL DEFAULT 0 AFTER weekly_wins_count');
CALL tcm_add_column('players', 'stats_week_start',     'DATE NULL AFTER weekly_win_rate');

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
    (5, 'ABANDONED', 'Abandoned (forfeit)');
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
-- 10. Especialização ERM users -> players / stores (versão 2.5)
-- ----------------------------------------------------------------------------

-- 10.1 Todo o jogador tem a sua linha em players (antes era criada "quando calhava")
INSERT IGNORE INTO players (user_id)
SELECT id FROM users WHERE account_type_id = 1;

-- 10.2 Linhas de subclasse que não correspondem ao tipo de conta são inválidas
--      (ex.: uma loja que tinha ficado com "perfil de jogador")
DELETE p FROM players p JOIN users u ON u.id = p.user_id WHERE u.account_type_id <> 1;
DELETE s FROM stores  s JOIN users u ON u.id = s.user_id WHERE u.account_type_id <> 2;

-- 10.3 Atributos só de jogador: passam de users para players
CALL tcm_add_column('players', 'is_visible',           'TINYINT(1) NOT NULL DEFAULT 1 AFTER bio');
CALL tcm_add_column('players', 'visibility_radius_km', 'DECIMAL(5, 2) NOT NULL DEFAULT 5.00 AFTER is_visible');
CALL tcm_copy_visibility();
CALL tcm_drop_column('users', 'is_visible');
CALL tcm_drop_column('users', 'visibility_radius_km');

-- 10.4 Superclasse: (id, account_type_id) é o alvo das FKs das subclasses
CALL tcm_add_unique('users', 'uq_users_id_type', 'id, account_type_id');

-- 10.5 players: PK = user_id, discriminante fixo e FK composta para users
CALL tcm_drop_fks_to('players', 'user_id', 'users', 'fk_players_user');
CALL tcm_subclass_pk('players');
CALL tcm_drop_index('players', 'user_id');
CALL tcm_add_column('players', 'account_type_id', 'TINYINT UNSIGNED AS (1) STORED NOT NULL AFTER user_id');
CALL tcm_add_fk('players', 'fk_players_user',
    'FOREIGN KEY (user_id, account_type_id) REFERENCES users(id, account_type_id) ON DELETE CASCADE ON UPDATE RESTRICT');

-- 10.6 stores: o mesmo
CALL tcm_drop_fks_to('stores', 'user_id', 'users', 'fk_stores_user');
CALL tcm_subclass_pk('stores');
CALL tcm_drop_index('stores', 'user_id');
CALL tcm_add_column('stores', 'account_type_id', 'TINYINT UNSIGNED AS (2) STORED NOT NULL AFTER user_id');
CALL tcm_add_fk('stores', 'fk_stores_user',
    'FOREIGN KEY (user_id, account_type_id) REFERENCES users(id, account_type_id) ON DELETE CASCADE ON UPDATE RESTRICT');

-- 10.7 Relações que só existem para jogadores / lojas apontam para a subclasse.
--      Primeiro limpam-se linhas que já violavam a regra (não deviam existir).
DELETE FROM player_games             WHERE user_id    NOT IN (SELECT user_id FROM players);
DELETE FROM player_locations         WHERE user_id    NOT IN (SELECT user_id FROM players);
DELETE FROM tournament_registrations WHERE user_id    NOT IN (SELECT user_id FROM players);
DELETE FROM tournament_participants  WHERE user_id    NOT IN (SELECT user_id FROM players);
DELETE FROM store_ratings            WHERE rater_id   NOT IN (SELECT user_id FROM players)
                                        OR store_user_id NOT IN (SELECT user_id FROM stores);
DELETE FROM match_ratings            WHERE rater_id   NOT IN (SELECT user_id FROM players)
                                        OR rated_id   NOT IN (SELECT user_id FROM players);
DELETE FROM match_messages           WHERE sender_id  NOT IN (SELECT user_id FROM players);
UPDATE match_participants SET reported_winner_id = NULL
 WHERE reported_winner_id IS NOT NULL AND reported_winner_id NOT IN (SELECT user_id FROM players);
DELETE FROM match_participants       WHERE user_id    NOT IN (SELECT user_id FROM players);
UPDATE matches SET winner_id = NULL
 WHERE winner_id IS NOT NULL AND winner_id NOT IN (SELECT user_id FROM players);
DELETE FROM matches                  WHERE created_by NOT IN (SELECT user_id FROM players);

CALL tcm_point_fk('player_games', 'user_id', 'players', 'fk_player_games_player',
    'FOREIGN KEY (user_id) REFERENCES players(user_id) ON DELETE CASCADE ON UPDATE CASCADE');

CALL tcm_point_fk('player_locations', 'user_id', 'players', 'fk_player_locations_player',
    'FOREIGN KEY (user_id) REFERENCES players(user_id) ON DELETE CASCADE ON UPDATE CASCADE');

CALL tcm_point_fk('tournament_registrations', 'user_id', 'players', 'fk_tournament_registrations_player',
    'FOREIGN KEY (user_id) REFERENCES players(user_id) ON DELETE CASCADE ON UPDATE CASCADE');

CALL tcm_point_fk('tournament_participants', 'user_id', 'players', 'fk_tournament_participants_player',
    'FOREIGN KEY (user_id) REFERENCES players(user_id) ON DELETE CASCADE ON UPDATE CASCADE');

CALL tcm_point_fk('store_ratings', 'store_user_id', 'stores', 'fk_store_ratings_store',
    'FOREIGN KEY (store_user_id) REFERENCES stores(user_id) ON DELETE CASCADE ON UPDATE CASCADE');
CALL tcm_point_fk('store_ratings', 'rater_id', 'players', 'fk_store_ratings_player',
    'FOREIGN KEY (rater_id) REFERENCES players(user_id) ON DELETE CASCADE ON UPDATE CASCADE');

CALL tcm_point_fk('matches', 'created_by', 'players', 'fk_matches_created_by_player',
    'FOREIGN KEY (created_by) REFERENCES players(user_id) ON DELETE CASCADE ON UPDATE CASCADE');
CALL tcm_point_fk('matches', 'winner_id', 'players', 'fk_matches_winner_player',
    'FOREIGN KEY (winner_id) REFERENCES players(user_id) ON DELETE SET NULL ON UPDATE CASCADE');

CALL tcm_point_fk('match_participants', 'user_id', 'players', 'fk_match_participants_player',
    'FOREIGN KEY (user_id) REFERENCES players(user_id) ON DELETE CASCADE ON UPDATE CASCADE');
CALL tcm_point_fk('match_participants', 'reported_winner_id', 'players', 'fk_match_participants_reported_winner',
    'FOREIGN KEY (reported_winner_id) REFERENCES players(user_id) ON DELETE SET NULL ON UPDATE CASCADE');

CALL tcm_point_fk('match_ratings', 'rater_id', 'players', 'fk_match_ratings_rater_player',
    'FOREIGN KEY (rater_id) REFERENCES players(user_id) ON DELETE CASCADE ON UPDATE CASCADE');
CALL tcm_point_fk('match_ratings', 'rated_id', 'players', 'fk_match_ratings_rated_player',
    'FOREIGN KEY (rated_id) REFERENCES players(user_id) ON DELETE CASCADE ON UPDATE CASCADE');

CALL tcm_point_fk('match_messages', 'sender_id', 'players', 'fk_match_messages_sender_player',
    'FOREIGN KEY (sender_id) REFERENCES players(user_id) ON DELETE CASCADE ON UPDATE CASCADE');

-- ----------------------------------------------------------------------------
-- Limpeza dos procedimentos auxiliares
-- ----------------------------------------------------------------------------
DROP PROCEDURE IF EXISTS tcm_add_column;
DROP PROCEDURE IF EXISTS tcm_add_index;
DROP PROCEDURE IF EXISTS tcm_add_fk;
DROP PROCEDURE IF EXISTS tcm_replace_check;
DROP PROCEDURE IF EXISTS tcm_drop_column;
DROP PROCEDURE IF EXISTS tcm_drop_index;
DROP PROCEDURE IF EXISTS tcm_add_unique;
DROP PROCEDURE IF EXISTS tcm_drop_fks_to;
DROP PROCEDURE IF EXISTS tcm_rename_table;
DROP PROCEDURE IF EXISTS tcm_subclass_pk;
DROP PROCEDURE IF EXISTS tcm_copy_visibility;
DROP PROCEDURE IF EXISTS tcm_point_fk;

SELECT 'Database updated. Now run seed.sql.' AS result;
