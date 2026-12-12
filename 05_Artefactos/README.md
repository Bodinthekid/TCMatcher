# TCMatcher — Setup e novidades da versão 2.0

O TCMatcher junta a comunidade de Trading Card Games (Magic, Pokémon, One Piece, Yu-Gi-Oh!) num só sítio: descobrir jogadores e lojas por perto, conexões, comunidades, eventos, mensagens diretas e, a partir desta versão, **matchmaking** com desafios, mesas de Commander e chat da mesa.

| Pasta | Conteúdo |
|---|---|
| `Aplicacao_Movel/` | App Flutter (Android, iOS, web) |
| `Backend/` | API Node.js + Express |
| `Base_Dados/` | Scripts MySQL: `create.sql` (estrutura), `seed.sql` (dados de referência), `populate.sql` (dados de teste) |

---

## 1. Requisitos

- **MySQL 8** (ou compatível)
- **Node.js 18+** e npm
- **Flutter** (SDK 3.13 ou superior; ver `pubspec.yaml`)
- Telemóvel Android ou emulador e o computador **na mesma rede Wi-Fi** (o app fala com a API pelo IP local)

---

## 2. Instalação do zero (base de dados nova)

### 2.1 Base de dados

```bash
mysql -u root -p < Base_Dados/create.sql   # estrutura: tabelas e índices
mysql -u root -p < Base_Dados/seed.sql     # dados de referência
```

| Ficheiro | Conteúdo |
|---|---|
| `create.sql` | Só a estrutura: todas as tabelas e índices da versão 2.0, incluindo matchmaking e chat da mesa. |
| `seed.sql` | Só dados de referência: tipos de conta, níveis de experiência, tipos de torneio, estados de conexão e de presença, jogos (Magic = 1, Pokémon = 2, One Piece = 3, Yu-Gi-Oh! = 4), estados/origens/resultados de partida e formatos de jogo. |
| `populate.sql` | Dados de teste (opcional). |

- Corre **sempre o `create.sql` primeiro** e o `seed.sql` a seguir: os dados dependem das tabelas.
- O `seed.sql` usa `INSERT IGNORE`: podes corrê-lo outra vez (por exemplo, depois de acrescentar um jogo) sem duplicar nem alterar o que já existe.

> ⚠️ O `populate.sql` está desatualizado (usa uma coluna `account_type` que já não existe) e começa com `TRUNCATE TABLE users`. **Não o corras** numa base de dados com contas reais. Para testar, cria as contas pelo próprio app.

### 2.2 Backend

```bash
cd Backend
npm install
```

Cria o ficheiro `Backend/.env`:

```env
PORT=3000

DB_HOST=localhost
DB_PORT=3306
DB_USER=root
DB_PASSWORD=a_tua_password
DB_NAME=tcmatcher_db

# Segredos (usa textos longos e aleatórios; nunca os partilhes nem os metas no git)
JWT_SECRET=...
LOCATION_SECRET=...

GOOGLE_MAPS_API_KEY=...
DEBUG=false
```

- `JWT_SECRET` assina as sessões.
- `LOCATION_SECRET` é usado para aproximar a localização dos jogadores (células de ~500 m). **Se mudar, as localizações guardadas deixam de bater certo**: os jogadores só têm de voltar a ligar "Available to play".

Arrancar:

```bash
npm start
```

Deve aparecer `Servidor a correr na porta 3000`.

### 2.3 App Flutter

```bash
cd Aplicacao_Movel
./update_ip.sh        # escreve o IP do Mac no .env (API_BASE_URL=http://<ip>:3000/api)
flutter pub get
flutter run
```

- No Windows usa `windows_update_ip.bat`.
- Se o IP do computador mudar (outra rede Wi-Fi), corre o `update_ip.sh` outra vez e faz **hot restart**.

---

## 3. Atualizar uma instalação que já existe (versão 1 → 2.0)

As antigas migrações foram integradas no `create.sql` e no `seed.sql`, que são agora a única fonte da estrutura e dos dados de referência.

### 3.1 Se já corrías a versão 2.0 em desenvolvimento

Se já tinhas corrido as migrações `001_matchmaking.sql` e `002_match_chat.sql`, a estrutura já está certa. Corre só o seed, para garantir os dados de referência que antes não existiam (tipos de conta, presença, etc.):

```bash
mysql -u root -p < Base_Dados/seed.sql
```

Confirma:

```sql
USE tcmatcher_db;
SHOW TABLES LIKE 'match%';         -- matches, match_statuses, match_participant_statuses,
                                   -- match_origins, match_results, match_participants,
                                   -- match_ratings, match_messages (+ matches_legacy_backup)
SELECT COUNT(*) FROM game_formats; -- 10
```

### 3.2 Se a base de dados ainda é da versão 1

A forma mais simples é **recriar** a base de dados. Isto apaga os dados, por isso exporta primeiro o que quiseres guardar:

```bash
mysqldump -u root -p tcmatcher_db > backup_antes_v2.sql
mysql -u root -p -e "DROP DATABASE tcmatcher_db;"
mysql -u root -p < Base_Dados/create.sql
mysql -u root -p < Base_Dados/seed.sql
```

Depois recria as contas pelo app (ou importa à mão as linhas que precisares do backup).

### 3.3 Jogos favoritos das contas existentes

Na versão anterior os jogos favoritos **nunca eram gravados** no servidor (bug corrigido nesta versão). Por isso as contas antigas estão sem jogos favoritos, e o matchmaking só mostra quem joga o jogo escolhido.

Em cada conta: **Profile → Edit profile → marca os jogos → Save**.

Para confirmar no MySQL:

```sql
SELECT u.id, u.name, GROUP_CONCAT(pg.game_id) AS jogos
FROM users u LEFT JOIN player_games pg ON pg.user_id = u.id
WHERE u.account_type_id = 1
GROUP BY u.id, u.name;
```

### 3.4 Reinicia tudo

1. Backend: `Ctrl+C` e `npm start`.
2. App: `flutter run` (ou **hot restart** com `R`; o hot reload com `r` não chega).

---

## 4. O que mudou na versão 2.0

### Mensagens diretas e comunidades
- Removidos os logs de teste (`REFRESH_DMS_*`, `SELECT_DMS_TAP`, contadores de DMs, rastreio `[unread]`, URL/status das lojas). Os logs de erro mantêm-se.
- **Avatares**: URL vazia, `"null"` ou `file:///` deixou de rebentar o `NetworkImage`; aparece um ícone ou a inicial do nome. Caminhos do servidor (`/uploads/avatars/...`) passaram a aparecer.
- **Pesquisa de conexões nas DMs**: botão "New message" ao lado da pesquisa, com a lista de todas as conexões para iniciar uma conversa. A pesquisa ignora acentos, maiúsculas e o `@`.
- Abrir uma DM a partir do perfil ou do matchmaking passou a **carregar o histórico** da conversa.

### Perfil
- **Jogos favoritos gravados corretamente** (ids do app `'magic'`… convertidos para os ids da base de dados) e carregados do servidor ao abrir o perfil.
- O **estado de presença** (Online / Available to Play / Offline) passou a ser gravado no servidor.

### Matchmaking (aba Matches)
- **Pesquisa de jogadores** por nome ou @username (para quem conheceste pessoalmente).
- **Filtros**: jogo e formato (cartão do topo), distância e estilo (Casual/Competitive).
- **Lista de jogadores disponíveis** (Online ou Available to Play, a partilhar localização), ordenada por compatibilidade ("fit"), com destaque **Strong match**. Só mostra distância aproximada (patamares de 500 m), nunca coordenadas.
- **Desafios 1×1**: botão *Challenge* → formato, estilo e quando jogar (Now = 30 min, In 30 min = 1h30, Tonight = fim do dia, This weekend = fim de domingo).
- **Mesas de Commander (até 6)**: *Add to table* em cada jogador e barra "Send invites".
- **Your matches**: secção que abre e fecha, com convites recebidos (Accept/Decline), enviados (Start/Cancel) e partidas em andamento. Abre sozinha quando chega um convite novo.
- **Estados bloqueados** nos cartões: *Invite sent*, *Respond to invite*, *Match scheduled*, *Playing with you*, *At your table*, *In a match*, *Finish your match first*. Quem já tem partida contigo sai do Strong match.
- **Badge** na aba Matches com os convites por responder (atualiza a cada 8 s).
- **Chat da mesa** (Commander): conversa de grupo só para quem aceitou; fica só-leitura 24 h depois do fim. O botão *Chat* também permite mensagem privada a cada jogador.
- Layout ajustável a qualquer tamanho de ecrã (botões que encolhem, linhas que quebram, largura máxima em ecrãs largos).

### Regras no servidor
- Máximo **10 partidas criadas por hora** e **3 convites pendentes** por jogador; sem convites duplicados para o mesmo jogador.
- Quem está numa partida em andamento não aparece na lista dos outros e não pode criar outra.
- Num Commander, quem não respondeu fica de fora quando o anfitrião começa; se deixar de haver jogadores suficientes, a partida é cancelada.
- Convites expiram sozinhos.

### Base de dados
- `create.sql` passou a conter **só a estrutura**, já com as tabelas de matchmaking (`matches`, `match_participants`, `match_ratings`, `game_formats`, tabelas de estados) e do chat da mesa (`match_messages`).
- Novo `seed.sql` com **todos os dados de referência**. Antes, as tabelas de referência ficavam vazias e uma base de dados nova falhava logo no primeiro registo.
- As migrações temporárias (`migrations/`) foram integradas nestes dois ficheiros e removidas.

---

## 5. Novos endpoints da API

Todos exigem `Authorization: Bearer <token>`.

| Método | Caminho | Para quê |
|---|---|---|
| GET | `/api/matchmaking/formats` | Jogos e formatos (nº de jogadores) |
| GET | `/api/matchmaking/candidates?game_id=&format_id=&radius_km=&play_style=` | Jogadores disponíveis por perto |
| GET | `/api/matchmaking/players/search?q=` | Pesquisa por nome/@username (mín. 2 letras, máx. 20 resultados) |
| POST | `/api/matches` | Criar partida e convidar (`format_id`, `invited_user_ids`, `origin`, `play_style`, `start_time`) |
| GET | `/api/matches/active` | As minhas partidas ativas e convites |
| POST | `/api/matches/:id/accept` · `/decline` · `/start` · `/cancel` | Responder / começar / cancelar |
| GET | `/api/matches/:id/messages?after_id=` | Chat da mesa (só mensagens novas) |
| POST | `/api/matches/:id/messages` | Enviar mensagem no chat da mesa (`content`, máx. 1000 carateres) |

---

## 6. Como testar (2 contas)

1. Em cada conta: marca **Magic** nos jogos favoritos (Edit profile) e liga **Available to play** no Discover.
2. Conta A → Matches → **Find players**: a conta B aparece.
3. A → **Challenge** B. Em ≤ 8 s aparece o badge em B → **Accept**.
4. A → **Start match**. As duas contas ficam "Playing with you" e somem da lista de outros jogadores.
5. A → **Cancel match**.
6. Muda o formato para **Commander**, *Add to table*, *Send invites*; B aceita; ambos → **Chat → Table chat**.

---

## 7. Problemas conhecidos e próximos passos

- **Ainda não existe "Finish"/reportar resultado**: por agora uma partida em andamento termina com *Cancel match*. Próxima etapa: reporte (ganhei/perdi/empate), consenso (maioria sem conflito no Commander), prazo de 24 h, win rate geral, por jogo e por formato.
- **Início por QR code**, loja sugerida, avaliação de sportsmanship, revanche: planeados.
- O filtro "Start time" só define o prazo do convite; ainda não filtra os outros jogadores.
- `populate.sql` está desatualizado (ver 2.1).
- No **Chrome**, como o app escala pela largura da janela, tudo fica grande numa janela larga.
- O mapa do Discover (`/api/players/nearby`) devolve `avatar` em vez de `avatar_url`, por isso as fotos não aparecem no mapa.

---

## 8. Reverter

- **Base de dados**: `mysql -u root -p tcmatcher_db < backup_antes_v2.sql`. Em bases de dados que correram a antiga migração 001, a `matches` da versão 1 também ficou guardada em `matches_legacy_backup`.
- **Código**: os ficheiros originais alterados estão em `Aplicacao_Movel/.claude_backup_*/` (extensão `.bak`). Podes apagar estas pastas quando a versão 2.0 estiver validada; não as incluas no git.
