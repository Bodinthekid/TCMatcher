# TCMatcher — Setup e novidades da versão 2.3

O TCMatcher junta a comunidade de Trading Card Games (Magic, Pokémon, One Piece, Yu-Gi-Oh!) num só sítio: descobrir jogadores e lojas por perto, conexões, comunidades, eventos, mensagens diretas e, a partir desta versão, **matchmaking** com desafios, mesas de Commander e chat da mesa.

| Pasta | Conteúdo |
|---|---|
| `Aplicacao_Movel/` | App Flutter (Android, iOS, web) |
| `Backend/` | API Node.js + Express |
| `Base_Dados/` | Scripts MySQL: `create.sql` (estrutura), `upgrade.sql` (atualizar uma base existente), `seed.sql` (dados de referência), `populate.sql` (dados de teste) |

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
| `upgrade.sql` | Leva uma base de dados **que já existe** até à estrutura atual do `create.sql`, sem apagar dados (ver secção 3). |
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
flutter pub get       # obrigatório na 2.1: pacotes novos qr_flutter e mobile_scanner
flutter run
```

- No Windows usa `windows_update_ip.bat`.
- Se o IP do computador mudar (outra rede Wi-Fi), corre o `update_ip.sh` outra vez e faz **hot restart**.

---

## 3. Atualizar uma instalação que já existe (versão 1 → 2.0)

As antigas migrações foram integradas no `create.sql` e no `seed.sql`, que são agora a única fonte da estrutura e dos dados de referência.

### 3.1 Atualizar a estrutura (sempre que alguém mudar o `create.sql`)

O `create.sql` só se aplica a bases de dados **novas**. Quando alguém do grupo muda uma tabela, quem já tem a base de dados criada corre:

```bash
mysql -u root -p < Base_Dados/upgrade.sql
mysql -u root -p < Base_Dados/seed.sql
```

- O `upgrade.sql` só acrescenta o que falta (tabelas, colunas, índices, regras) e **não apaga dados**. Pode correr-se várias vezes.
- Sintoma típico de que falta correr o `upgrade.sql`: erros no backend como `Unknown column '...' in 'field list'` ou `Table '...' doesn't exist`.

> **Regra do grupo:** quem mudar uma tabela no `create.sql` acrescenta o passo equivalente no `upgrade.sql` (há exemplos lá dentro para coluna, índice, chave estrangeira e tabela nova) e avisa os outros para o correrem.

Confirma:

```sql
USE tcmatcher_db;
SHOW COLUMNS FROM player_locations;   -- inclui presence_mode, play_style_id, is_ready
SELECT COUNT(*) FROM game_formats;    -- 10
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

## 4. O que mudou

### Comunidades — membros-loja (sem mudanças na base de dados)

- **Membros**: a loja aparece com o nome da loja e o selo STORE; tocar abre o **perfil da loja** (antes abria um perfil de jogador). O email dos membros deixou de ser enviado.
- Nas mensagens dos canais o autor-loja aparece com o nome da loja e o selo STORE.
- Corrigido o ecrã vermelho `'_dependents.isEmpty'` ao fechar diálogos com campos de texto (criar canal/comunidade, editar comunidade, palavra-passe, suporte).

### Versão 2.3 — torneios mais seguros

- **Tutorial de boas-vindas** (inglês): aparece na 1.ª abertura do app no telemóvel, depois do splash e antes do login (9 páginas; cada uma mostra um ecrã real do app, montado com os próprios widgets e dados de exemplo). Pode ser revisto em Settings → App Tutorial. Para voltar a mostrá-lo a todos, subir `_version` em `services/shared/tutorial_service.dart`.

- **Privados de verdade**: a lista (`GET /api/tournaments`) só mostra torneios privados ao organizador, a quem já está inscrito e às **conexões do organizador**. O código de convite (`invite_token`) só é devolvido ao organizador. (O convite por link fica para depois.)
- **Oficiais só para lojas**: tipos com `requires_store` (OFFICIAL) só podem ser criados por contas de loja.
- **Validações no servidor**: jogo existente, título 3–150 carateres, data no futuro (até 1 ano), vagas 2–256, taxa 0–1000, coordenadas válidas.
- **Regras de tempo**: inscrições fecham quando o torneio começa; só se termina depois da hora de início; torneios terminados não se editam nem se apagam (ficam no histórico).
- **Classificação**: posições de 1 até ao nº de inscritos, sem jogadores nem posições repetidas (pode classificar só o top N).
- **Avisos**: mudar data/local ou apagar o torneio notifica os inscritos.
- **Edição**: o organizador também pode mudar data e vagas (nunca abaixo do nº de inscritos).
- **App**: as mensagens de erro passam a ser as do servidor (ex.: "Este torneio já começou").
- Nenhuma mudança na base de dados.

### Versão 2.2 — abandonar partida

- No cartão da partida (menu **⋮**) e na folha de confirmar o vencedor: **Abandon match**, a jogar ou durante a votação.
- **Desistência = derrota** para quem sai (conta sempre para as estatísticas, mesmo que a mesa depois não confirme).
- **1×1** (ou se só sobrar 1 jogador): o outro fica logo com a **vitória**.
- **Commander**: a mesa continua sem quem saiu; os votos que lhe davam a vitória são anulados e as regras normais decidem com quem ficou.
- O nº de abandonos aparece no **perfil** e nos **cartões do matchmaking**; no histórico a partida aparece como *Forfeit*.
- Antes de a partida começar continua a ser *Leave* / *Cancel* (sem efeito nas estatísticas).
- Base de dados: estado de participante `ABANDONED` (id 5) e coluna `match_participants.abandoned_at` → corre `upgrade.sql` e `seed.sql`.

### Versão 2.1 — resultado, estatísticas, QR code, revanche e loja sugerida

**Resultado da partida (regras combinadas pelo grupo)**
- **Finish match** → cada jogador vota no vencedor ou empate.
- **1×1**: confirma quando os dois votam o mesmo.
- **Commander / multiplayer**: confirma quando **mais de metade** da mesa vota o mesmo e **ninguém** vota diferente (ex.: mesa de 4 → 3 votos iguais).
- Votos diferentes → **em disputa**; podem voltar a votar.
- **Prazo de 24 h**: sem acordo até lá, a partida fica **não confirmada** e não conta para as estatísticas. O servidor fecha os prazos a cada 5 min e sempre que alguém abre as partidas. Votos depois do prazo são recusados.
- Regras num só sítio: `Backend/src/services/matchResult.js`.

**Estatísticas**
- **Win rate = (vitórias + 0,5 × empates) / partidas** (também na estatística semanal).
- Perfil → Matches: **This week** e **All time** (partidas, V-D-E e win rate), com detalhe **por jogo** e **por formato**.

**Avaliação (sportsmanship)** — feita pelo grupo: 0 a 5 estrelas + comentário depois de o resultado ser confirmado; média no perfil.

**Notificações** — feitas pelo grupo: convites, fim de partida, disputa, resultado, avaliações.

**Início por QR code**
- Aba Matches → **Playing in person?** → *Show QR* (escolhe formato e estilo) ou *Scan QR*.
- 1×1: quando o outro lê o QR, a partida **começa logo**. Commander: cada um lê o QR e entra na mesa; o anfitrião carrega em *Start match*.
- Num desafio aceite, quem o criou tem um ícone de QR no cartão para começar quando estiverem juntos.
- Cada código vale **2 minutos** e renova-se sozinho; só o *hash* fica guardado na base de dados.

**Revanche** — no histórico do perfil, botão ↻ até 24 h depois do fim: convida os mesmos jogadores, com o mesmo jogo, formato e estilo.

**Loja sugerida** — nas partidas à espera ou a decorrer aparece *Suggested place*: a loja do mapa mais perto do ponto médio dos jogadores (até 15 km). As localizações só são usadas no servidor; o app recebe só a loja e a distância aproximada até ti.

**Ainda não feito (combinado para depois)**: anti-fraude (máx. 3 partidas/dia entre o mesmo grupo a contar para as estatísticas) e ELO no modo Competitive.

### Versão 2.0

#### Mensagens diretas e comunidades
- Removidos os logs de teste (`REFRESH_DMS_*`, `SELECT_DMS_TAP`, contadores de DMs, rastreio `[unread]`, URL/status das lojas). Os logs de erro mantêm-se.
- **Avatares**: URL vazia, `"null"` ou `file:///` deixou de rebentar o `NetworkImage`; aparece um ícone ou a inicial do nome. Caminhos do servidor (`/uploads/avatars/...`) passaram a aparecer.
- **Pesquisa de conexões nas DMs**: botão "New message" ao lado da pesquisa, com a lista de todas as conexões para iniciar uma conversa. A pesquisa ignora acentos, maiúsculas e o `@`.
- Abrir uma DM a partir do perfil ou do matchmaking passou a **carregar o histórico** da conversa.

#### Perfil
- **Jogos favoritos gravados corretamente** (ids do app `'magic'`… convertidos para os ids da base de dados) e carregados do servidor ao abrir o perfil.
- O **estado de presença** (Online / Available to Play / Offline) passou a ser gravado no servidor.

#### Matchmaking (aba Matches)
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

#### Regras no servidor
- Máximo **10 partidas criadas por hora** e **3 convites pendentes** por jogador; sem convites duplicados para o mesmo jogador.
- Quem está numa partida em andamento não aparece na lista dos outros e não pode criar outra.
- Num Commander, quem não respondeu fica de fora quando o anfitrião começa; se deixar de haver jogadores suficientes, a partida é cancelada.
- Convites expiram sozinhos.

#### Base de dados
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
| GET | `/api/matches/:id` | Detalhe de uma partida |
| POST | `/api/matches/:id/finish` | Terminar a partida (abre o prazo de 24 h para votar) |
| POST | `/api/matches/:id/report` | Votar no resultado (`winner_id` ou `is_draw: true`) |
| POST | `/api/matches/:id/rate` | Avaliar oponentes (`ratings: [{rated_id, stars 0–5, comment}]`) |
| POST | `/api/matches/qr` | Criar partida presencial e obter o QR (`format_id`, `play_style`) |
| POST | `/api/matches/:id/qr-token` | Novo QR para uma partida à espera que eu criei |
| POST | `/api/matches/join-qr` | Entrar pela leitura do QR (`token`) |
| POST | `/api/matches/:id/rematch` | Revanche (até 24 h depois do fim) |
| POST | `/api/matches/:id/abandon` | Abandonar a partida a jogar ou a votar (desistência = derrota) |
| GET | `/api/players/:userId/profile` | Perfil público com estatísticas (`stats`: geral, por jogo, por formato) |

---

## 6. Como testar (2 contas)

1. Em cada conta: marca **Magic** nos jogos favoritos (Edit profile) e liga **Available to play** no Discover.
2. Conta A → Matches → **Find players**: a conta B aparece.
3. A → **Challenge** B. Em ≤ 8 s aparece o badge em B → **Accept**.
4. A → **Start match**. As duas contas ficam "Playing with you" e somem da lista de outros jogadores.
5. A → **Cancel match**.
6. Muda o formato para **Commander**, *Add to table*, *Send invites*; B aceita; ambos → **Chat → Table chat**.
7. **QR**: A → *Show QR* (Standard); B → *Scan QR*. A partida começa logo nas duas contas.
8. **Resultado**: *Finish match* → os dois votam no mesmo vencedor → "Result confirmed" → avaliar → Perfil → Matches mostra o resultado em *This week* e *All time*.
9. **Disputa**: votem em vencedores diferentes → "Disputed"; um muda o voto → confirma.
10. **Revanche**: no histórico do perfil, ↻ → B recebe o convite.
11. **Abandonar**: comecem uma partida; B → ⋮ → *Abandon match*. A fica com vitória, B com derrota; o perfil de B mostra "1 abandoned match".

---

## 7. Problemas conhecidos e próximos passos

- **Anti-fraude** (máx. 3 partidas/dia entre o mesmo grupo) e **ELO**: planeados.
- A loja sugerida só aparece se pelo menos um jogador tiver partilhado localização nas últimas 24 h e houver uma loja do mapa a menos de 15 km.
- O *Scan QR* precisa de câmara: no Chrome funciona com a câmara do computador (o browser pede permissão).
- O filtro "Start time" só define o prazo do convite; ainda não filtra os outros jogadores.
- `populate.sql` está desatualizado (ver 2.1).
- A tabela `tournament_registrations` (com check-in) não é usada; as inscrições estão em `tournament_participants`.
- Convite por link/código para torneios privados: planeado.
- No **Chrome**, como o app escala pela largura da janela, tudo fica grande numa janela larga.

---

## 8. Reverter

- **Base de dados**: `mysql -u root -p tcmatcher_db < backup_antes_v2.sql`. Em bases de dados que correram a antiga migração 001, a `matches` da versão 1 também ficou guardada em `matches_legacy_backup`.
- **Código**: os ficheiros originais alterados estão em `Aplicacao_Movel/.claude_backup_*/` (extensão `.bak`). Podes apagar estas pastas quando a versão 2.0 estiver validada; não as incluas no git.
