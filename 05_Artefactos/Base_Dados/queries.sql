-- Utilizadores & Perfis Queries

-- Listar administradores
SELECT u.id, u.name, u.username, u.email, u.created_at
FROM users u
JOIN account_types at ON u.account_type_id = at.id
WHERE at.code = 'ADMIN';

-- Listar todos os jogadores com nível de experiência e estado de presença
SELECT u.id,
       u.name,
       u.username,
       u.email,
       el.name AS experience_level,
       ps.name AS presence_status,
       p.is_visible,
       p.visibility_radius_km,
       p.weekly_matches_count,
       p.weekly_wins_count,
       p.weekly_win_rate
FROM players p
JOIN users u              ON p.user_id = u.id
JOIN experience_levels el ON p.experience_level_id = el.id
JOIN presence_statuses ps ON p.presence_status_id = ps.id
ORDER BY u.id;

-- Jogadores visíveis no radar com estilo de jogo
SELECT u.id,
       u.username,
       pl.game,
       pl.presence_mode,
       pst.name AS play_style,
       pl.is_ready,
       pl.lat,
       pl.lon,
       pl.updated_at
FROM player_locations pl
JOIN players p      ON pl.user_id = p.user_id
JOIN users u        ON p.user_id = u.id
JOIN play_styles pst ON pl.play_style_id = pst.id
WHERE p.is_visible = 1
ORDER BY pl.updated_at DESC;

-- Jogos favoritos de um jogador específico
SELECT g.id, g.name, g.description
FROM player_games pg
JOIN tcg_games g ON pg.game_id = g.id
WHERE pg.user_id = 1
ORDER BY g.name;

-- Lojas Queries

-- Listar lojas aprovadas com média de avaliações
SELECT s.user_id,
       s.store_name,
       u.email,
       s.address,
       s.phone,
       s.opening_hours,
       s.tables_count,
       ROUND(AVG(sr.stars), 1) AS media_avaliacao,
       COUNT(sr.id)            AS total_avaliacoes
FROM stores s
JOIN users u              ON s.user_id = u.id
LEFT JOIN store_ratings sr ON s.user_id = sr.store_user_id
WHERE s.status = 'approved'
GROUP BY s.user_id, s.store_name, u.email, s.address, s.phone, s.opening_hours, s.tables_count
ORDER BY media_avaliacao DESC, total_avaliacoes DESC;

-- Avaliações de uma loja específica
SELECT sr.id,
       u.username AS avaliador,
       t.title    AS torneio,
       sr.stars,
       sr.comment,
       sr.created_at
FROM store_ratings sr
JOIN users u           ON sr.rater_id = u.id
LEFT JOIN tournaments t ON sr.tournament_id = t.id
WHERE sr.store_user_id = 1
ORDER BY sr.created_at DESC;

-- Pesquisar lojas no mapa (OSM) por país ou cidade
SELECT id, name, city, address, postal_code, phone, website, opening_hours
FROM stores_map
WHERE country = 'Portugal'
  AND city LIKE '%Lisboa%'
ORDER BY name;

-- Jogos & Formatos Queries

-- Todos os jogos TCG disponíveis
SELECT id, name, description
FROM tcg_games
ORDER BY name;

-- Formatos de um jogo específico
SELECT gf.id,
       gf.code,
       gf.name,
       gf.min_players,
       gf.max_players
FROM game_formats gf
JOIN tcg_games g ON gf.game_id = g.id
WHERE g.id = 1
ORDER BY gf.id;

-- Torneios Queries

-- Torneios abertos com organizador, jogo e total de inscritos
SELECT t.id,
       t.title,
       g.name                                  AS jogo,
       tt.name                                 AS tipo_torneio,
       COALESCE(s.store_name, u.name)          AS organizador,
       COALESCE(s.store_name, t.location_name) AS local,
       t.start_time,
       t.max_slots,
       COUNT(tp.id)                            AS total_inscritos,
       t.entry_fee
FROM tournaments t
JOIN users u                    ON t.organizer_id = u.id
LEFT JOIN stores s              ON u.id = s.user_id
JOIN tournament_types tt        ON t.type_id = tt.id
JOIN tcg_games g                ON t.game_id = g.id
LEFT JOIN tournament_participants tp ON t.id = tp.tournament_id
WHERE t.status = 'OPEN'
  AND t.is_private = 0
GROUP BY t.id, t.title, g.name, tt.name, organizador, local, t.start_time, t.max_slots, t.entry_fee
ORDER BY t.start_time ASC;

-- Participantes e classificação de um torneio específico
SELECT tp.placement,
       u.id       AS user_id,
       u.username,
       tp.joined_at
FROM tournament_participants tp
JOIN users u ON tp.user_id = u.id
WHERE tp.tournament_id = 1
ORDER BY ISNULL(tp.placement), tp.placement ASC, tp.joined_at ASC;

-- Histórico de torneios de um jogador
SELECT t.id,
       t.title,
       g.name AS jogo,
       t.start_time,
       t.status,
       tp.placement
FROM tournament_participants tp
JOIN tournaments t ON tp.tournament_id = t.id
JOIN tcg_games g   ON t.game_id = g.id
WHERE tp.user_id = 1
ORDER BY t.start_time DESC;

-- Matchmaking & Partidas Queries

-- Listar partidas com jogo, formato, estado e vencedor
SELECT m.id,
       g.name         AS jogo,
       gf.name        AS formato,
       ms.code        AS estado,
       mo.code        AS origem,
       m.is_competitive,
       criador.username  AS criado_por,
       vencedor.username AS vencedor,
       m.is_draw,
       m.created_at,
       m.finished_at
FROM matches m
JOIN tcg_games g         ON m.game_id = g.id
JOIN game_formats gf     ON m.format_id = gf.id
JOIN match_statuses ms   ON m.status_id = ms.id
JOIN match_origins mo    ON m.origin_id = mo.id
JOIN users criador       ON m.created_by = criador.id
LEFT JOIN users vencedor ON m.winner_id = vencedor.id
ORDER BY m.created_at DESC;

-- Histórico de partidas de um jogador específico
SELECT m.id          AS match_id,
       g.name        AS jogo,
       gf.name       AS formato,
       ms.code       AS estado_partida,
       mr.code       AS resultado_jogador,
       mp.abandoned_at,
       m.finished_at
FROM match_participants mp
JOIN matches m            ON mp.match_id = m.id
JOIN tcg_games g          ON m.game_id = g.id
JOIN game_formats gf      ON m.format_id = gf.id
JOIN match_statuses ms    ON m.status_id = ms.id
LEFT JOIN match_results mr ON mp.result_id = mr.id
WHERE mp.user_id = 1
ORDER BY m.created_at DESC;

-- Participantes de uma partida específica
SELECT u.id       AS user_id,
       u.username,
       mps.code   AS estado_participante,
       mr.code    AS resultado,
       mp.reported_draw,
       mp.abandoned_at
FROM match_participants mp
JOIN users u                      ON mp.user_id = u.id
JOIN match_participant_statuses mps ON mp.status_id = mps.id
LEFT JOIN match_results mr        ON mp.result_id = mr.id
WHERE mp.match_id = 1;

-- Top 5 jogadores com melhor média de sportsmanship
SELECT u.id,
       u.username,
       ROUND(AVG(mr.stars), 2) AS media_sportsmanship,
       COUNT(*)                AS total_avaliacoes
FROM match_ratings mr
JOIN users u ON mr.rated_id = u.id
GROUP BY u.id, u.username
ORDER BY media_sportsmanship DESC, total_avaliacoes DESC
LIMIT 5;

-- Social, Comunidades & Mensagens Queries

-- Amigos / conexões aceites de um utilizador
SELECT u.id,
       u.username,
       u.name,
       u.avatar_url,
       uc.updated_at AS amigos_desde
FROM user_connections uc
JOIN connection_statuses cs ON uc.status_id = cs.id
JOIN users u ON u.id = IF(uc.requester_id = 1, uc.addressee_id, uc.requester_id)
WHERE cs.code = 'ACCEPTED'
  AND (uc.requester_id = 1 OR uc.addressee_id = 1)
ORDER BY u.username;

-- Pedidos de amizade pendentes recebidos por um utilizador
SELECT uc.id       AS connection_id,
       u.id        AS requester_id,
       u.username  AS requester_username,
       uc.created_at
FROM user_connections uc
JOIN connection_statuses cs ON uc.status_id = cs.id
JOIN users u                ON uc.requester_id = u.id
WHERE uc.addressee_id = 1
  AND cs.code = 'PENDING'
ORDER BY uc.created_at DESC;

-- Mensagens diretas (DM) entre dois utilizadores
SELECT cm.id,
       s.username AS remetente,
       r.username AS destinatario,
       cm.content,
       cm.is_read,
       cm.sent_at
FROM chat_messages cm
JOIN users s ON cm.sender_id = s.id
JOIN users r ON cm.receiver_id = r.id
WHERE (cm.sender_id = 1 AND cm.receiver_id = 2)
   OR (cm.sender_id = 2 AND cm.receiver_id = 1)
ORDER BY cm.sent_at ASC;

-- Comunidades públicas com dono, jogo e número de membros
SELECT c.id,
       c.name,
       c.description,
       u.username            AS dono,
       g.name                AS jogo,
       COUNT(cm.user_id)     AS total_membros,
       c.created_at
FROM communities c
JOIN users u                ON c.owner_id = u.id
LEFT JOIN tcg_games g       ON c.game_id = g.id
LEFT JOIN community_members cm ON c.id = cm.community_id
WHERE c.is_private = 0
GROUP BY c.id, c.name, c.description, u.username, g.name, c.created_at
ORDER BY total_membros DESC;

-- Canais de uma comunidade específica
SELECT cc.id,
       cc.category,
       cc.name,
       u.username AS criado_por,
       cc.created_at
FROM community_channels cc
JOIN users u ON cc.created_by = u.id
WHERE cc.community_id = 1
ORDER BY cc.category, cc.id;

-- Mensagens de um canal específico
SELECT ccm.id,
       u.username AS autor,
       ccm.content,
       ccm.sent_at
FROM community_channel_messages ccm
JOIN users u ON ccm.sender_id = u.id
WHERE ccm.channel_id = 1
ORDER BY ccm.sent_at ASC;

-- Notificações não lidas de um utilizador
SELECT n.id,
       nt.code AS tipo,
       n.title,
       n.subtitle,
       n.action_type,
       n.reference_id,
       n.created_at
FROM notifications n
JOIN notification_types nt ON n.type_id = nt.id
WHERE n.user_id = 1
  AND n.is_read = 0
ORDER BY n.created_at DESC;