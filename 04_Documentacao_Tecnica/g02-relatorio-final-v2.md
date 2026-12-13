**UNIVERSIDADE EUROPEIA / IADE | FACULDADE DE DESIGN, TECNOLOGIA E COMUNICAÇÃO** 

Licenciatura em Engenharia Informática  •  Projeto Multidisciplinar: Projeto Mobile (3.º Semestre / 2026-2027) 

# **TCMatcher - Relatório Final (Entrega 3)** 

_Plataforma de Geolocalização, Matchmaking e Gestão de Comunidades para Trading Card Games_ 

**Grupo:** Grupo 02   | **Data de Entrega:** 11 de dezembro de 2026   | **Repositório GitHub:** https://github.com/Bodinthekid/TCMatcher **Palavras-Chave:** Trading Card Games (TCG), Geolocalização, Flutter & Dart, Node.js, REST API, MySQL, Mobile, Matchmaking, Comunidades Locais. 

## **1. Identificação do Grupo e Corpo Docente** 

Este relatório apresenta a versão final do TCMatcher, o projeto que desenvolvemos para o Projeto Multidisciplinar do 3.º semestre da Licenciatura em Engenharia Informática, na Universidade Europeia / IADE. 

|**Estudante**|**N.º de Estudante**|**Curso**|**Email Institucional**|
|---|---|---|---|
|**Samuel Livramento Alves Longo**|20251469|Licenciatura em Engenharia<br>Informática|20251469@iade.pt|
|**Matheus Reis Correia Borges**|20250417|Licenciatura em Engenharia<br>Informática|20250417@iade.pt|
|**Elmer Otchali Safeca Moreso**|20250922|Licenciatura em Engenharia<br>Informática|20250922@iade.pt|
|**Henrique Alexandre Corrêa Carvalho**|20250852|Licenciatura em Engenharia<br>Informática|20250852@iade.pt|



**Corpo Docente e Unidades Curriculares:** Projeto de Desenvolvimento Móvel (Prof. Fábio Guilherme); Programação de Dispositivos Móveis (Prof. João Pedro Monge); Redes e Comunicações de Dados (Prof. Nathan Campos e Prof. Pedro Rosa); Bases de Dados (Prof. Miguel Boavida); Interfaces e Usabilidade (Prof.ª Paula Neves); Matemática Discreta (Prof. André Torcato e Prof. Ricardo de Sousa). 

## **2. Distribuição de Tarefas e Contribuição dos Elementos** 

A tabela abaixo mostra como dividimos o trabalho entre os quatro elementos do grupo ao longo do semestre. Cada linha perfaz um total de 100%. 

|**Tarefa Principal**|**Samuel**<br>**Longo**|**Matheus**<br>**Borges**|**Elmer**<br>**Moreso**|**Henrique**<br>**Carvalho**|**Total**|
|---|---|---|---|---|---|
|**Investigação UX, Personas e Testes de**<br>**Usabilidade**|25%|25%|25%|25%|100%|
|**Design System e Protótipos (Figma)**|25%|25%|25%|25%|100%|
|**Desenvolvimento da App Móvel (Flutter /**<br>**Dart)**|30%|30%|20%|20%|100%|
|**Desenvolvimento da API REST (Node.js /**<br>**Express) e BD (MySQL)**|30%|60%|5%|5%|100%|
|**Segurança, Autenticação e Integração Cliente-**<br>**Servidor**|20%|50%|15%|15%|100%|



TCMatcher - Relatório Final (Entrega 3) | Grupo 02 

|**Tarefa Principal**|**Samuel**<br>**Longo**|**Matheus**<br>**Borges**|**Elmer**<br>**Moreso**|**Henrique**<br>**Carvalho**|**Total**|
|---|---|---|---|---|---|
|**Componente de Matemática Discreta**|20%|20%|20%|40%|100%|
|**Documentação, Relatórios, Manual, Poster e**<br>**Vídeo**|20%|15%|25%|40%|100%|



## **3. Descrição da Aplicação e Problema a Resolver** 

O TCMatcher é uma aplicação móvel criada para jogadores e lojas de Trading Card Games (TCG), com foco em Magic: The Gathering, Pokémon TCG, One Piece Card Game e Yu-Gi-Oh!. A ideia principal é ajudar quem joga a encontrar adversários por perto num mapa interativo, indicar se está disponível e se procura jogos casuais ou competitivos, combinar partidas (tanto 1x1 como multiplayer, por exemplo mesas de Commander), participar em comunidades locais e inscrever-se em torneios. 

Na fase inicial, em Interfaces e Usabilidade, fizemos um questionário a seis jogadores e a uma loja, além de uma avaliação heurística da app Magic: The Gathering Companion (Grupo 02, 2026). Os resultados mostraram que todos os jogadores combinam jogos de forma espalhada por grupos de WhatsApp, Telegram ou Discord. Cinco em seis apontaram a confusão de horários e as desmarcações em cima da hora como os maiores problemas, juntamente com o receio de apanhar baralhos demasiado competitivos num encontro que era suposto ser descontraído. Do lado das lojas, a principal queixa é a dificuldade em divulgar torneios casuais fora dos grupos do costume e em saber com antecedência quantas pessoas vão aparecer. 

## **4. Objetivos e Motivação** 

Este projeto nasceu de um problema real que afeta quem joga cartas presencialmente: as comunidades estão fragmentadas por vários chats e redes sociais, o que torna difícil combinar uma simples partida ao fim da tarde ou dar visibilidade a lojas locais mais pequenas. Ao juntar vários TCG na mesma aplicação, quisemos atingir cinco objetivos concretos: 

- Tornar simples encontrar adversários por perto, permitindo ativar a disponibilidade e filtrar por jogo, formato e estilo (casual ou competitivo) sem nunca expor a morada exata de ninguém. 

- Reduzir desmarcações e mal-entendidos, concentrando os pedidos de partida (por desafio direto, pesquisa ou leitura de QR Code), a confirmação de resultados e o sistema de avaliações no mesmo sítio. 

- Ajudar as lojas locais a gerir eventos, dando-lhes um perfil comercial próprio (ligado ao OpenStreetMap e ao Google Maps) onde podem publicar torneios, controlar inscrições, fazer check-in e receber avaliações. 

- Criar um espaço para comunidades locais, com canais de conversa por tema, mensagens diretas, lista de conexões e notificações dentro da própria app. 

- Juntar na prática tudo o que trabalhámos nas várias cadeiras do semestre: desenvolvimento mobile em Flutter, API REST em Node.js, base de dados relacional em MySQL, design centrado no utilizador e modelação matemática. 

## **5. Público-Alvo e Personas** 

A aplicação dirige-se a dois públicos que dependem um do outro: jogadores de TCG (desde quem está a começar até jogadores de torneio) que querem jogar ao vivo, e lojas especializadas que organizam eventos e precisam de atrair e fidelizar a comunidade local. Com base na investigação inicial, definimos duas personas: 

|**Dimensão**|
|---|



**Persona 1: Sofia (Gestora de Loja) Persona 2: Jogador Puramente Casual** 

Universidade Europeia / IADE - Licenciatura em Engenharia Informática   |   Página 2 de 12 

TCMatcher - Relatório Final (Entrega 3) | Grupo 02 

|**Dimensão**|**Persona 1: Sofia (Gestora de Loja)**|**Persona 2: Jogador Puramente Casual**|
|---|---|---|
|**Perfil Demográfico**|31 anos, Moscavide (Lisboa), licenciada em<br>Gestão/Marketing. Gere uma loja local e organiza<br>torneios.|21 anos, Grande Lisboa, estudante universitário.<br>Joga Yu-Gi-Oh! ou Pokémon 1 a 3 vezes por mês.|
|**Dificuldades**|Pouco alcance nas redes sociais; dificuldade em<br>chamar jogadores casuais da zona; não consegue<br>prever quantas pessoas aparecem nos eventos.|Receio de apanhar baralhos hiper-competitivos;<br>alguma timidez ao falar com desconhecidos;<br>mensagens perdidas e horários trocados no<br>WhatsApp.|
|**O que Procura**|Publicar torneios em menos de 2 minutos com<br>vagas e preço claros; saber antes do dia quantos<br>jogadores estão inscritos; colocar a loja visível no<br>mapa.|Jogar de forma descontraída sem pressão<br>competitiva; conhecer pessoas na zona com o<br>mesmo nível e ritmo de jogo.|
|**Uso no TCMatcher**|Usa o Painel da Loja ao balcão para criar eventos,<br>acompanhar inscrições, fazer check-in e manter a<br>comunidade ativa.|Abre a app num intervalo das aulas, liga o estado<br>"Disponível para jogar" em modo "Casual" e envia<br>convites em poucos toques.|



## **6. Pesquisa de Mercado** 

Antes de avançarmos para o desenho final, analisámos as aplicações mais usadas por jogadores de TCG para perceber o que já existia e onde havia espaço para melhorar: 

|**Aplicação**|**Para que Serve**|**Limitações / Como nos Diferenciamos**|
|---|---|---|
|**Magic: The Gathering**<br>**Companion (Wizards of the**<br>**Coast, s.d.)**|Gestão de torneios oficiais de Magic:<br>The Gathering (avaliação de 4,7/5 na<br>App Store).|Só serve para um jogo e uma editora; não permite<br>descobrir jogadores casuais por perto.|
|**BANDAI TCG+ (BANDAI, s.d.)**|Inscrição e gestão de torneios oficiais<br>da Bandai (avaliação de 2,0/5 na App<br>Store).|Limitada aos jogos da Bandai; interface pouco prática e<br>sem ferramentas de matchmaking local.|
|**SpellTable**|Partidas remotas de Magic: The<br>Gathering através de webcam.|Pensada apenas para jogar à distância e só para Magic;<br>não promove encontros presenciais.|
||Encontros presenciais multi-jogo,|Junta vários TCG na mesma app, mostra quem está|
|**TCMatcher (Nossa Solução)**|matchmaking, comunidades e<br>eventos locais.|disponível por perto com indicação de nível/estilo e liga<br>jogadores a lojas locais.|



## **7. Descrição da Solução Implementada** 

### **7.1. Descrição Genérica da Solução** 

O TCMatcher foi desenvolvido como uma aplicação móvel em Flutter/Dart, ligada a uma API REST em Node.js (Express) e a uma base de dados MySQL (tcmatcher_db, com motor InnoDB e codificação utf8mb4). O sistema trabalha com dois perfis principais de utilização, Jogador (PLAYER) e Loja (STORE), além do perfil de administrador (ADMIN). Assim que alguém inicia sessão, a navegação e os ecrãs adaptam-se ao seu tipo de conta. 

Do lado do jogador, a app oferece um mapa interativo para ver adversários disponíveis e lojas na zona, controlo do estado de presença, escolha do raio de procura e dos jogos favoritos, criação de partidas 1x1 ou multiplayer (incluindo entrada rápida por QR Code e chat próprio da mesa), confirmação de resultados com estatísticas semanais, avaliações de outros jogadores e de lojas (de 0 a 5 estrelas), mensagens diretas e comunidades com canais. Já as lojas têm um perfil comercial completo (com ligação a registos do OpenStreetMap e Google Maps, 

Universidade Europeia / IADE - Licenciatura em Engenharia Informática   |   Página 3 de 12 

TCMatcher - Relatório Final (Entrega 3) | Grupo 02 

morada, horário, número de mesas e avaliações) e um painel para criar torneios, gerir presenças e registar classificações. 

### **7.2. Enquadramento nas Unidades Curriculares** 

Cada unidade curricular contribuiu para uma parte concreta do produto final: 

- **Programação de Dispositivos Móveis:** construção da app multiplataforma em Flutter/Dart, criação do servidor REST em Node.js, organização modular do código e trabalho em equipa no GitHub. 

- **Redes e Comunicações de Dados:** montagem da comunicação cliente-servidor em HTTP/JSON na rede local (porta 3000), definição dos pedidos e respostas REST e preparação da arquitetura para ligação segura em HTTPS. 

- **Bases de Dados:** desenho do Modelo Entidade-Relação Estendido (ERM-II) e implementação da base de dados tcmatcher_db (versão 2.5) em MySQL InnoDB, com especialização disjunta e parcial (users para players e stores), substituição de ENUMs por tabelas de referência e scripts de criação, seed, testes e atualização. 

- **Interfaces e Usabilidade:** questionários a jogadores e lojas, criação de personas, avaliação heurística da concorrência, Design System e protótipos no Figma, fechando com testes de usabilidade. 

- **Matemática Discreta:** aplicação do método de Monte Carlo para estimar e sugerir um raio de procura inicial ajustado à densidade local de jogadores, acompanhado pelas estatísticas semanais de partidas e vitórias. 

### **7.3. Requisitos Técnicos e Arquitetura da Solução** 

Organizámos a aplicação numa arquitetura Cliente-Servidor seguindo o padrão MVC (Model-View-Controller) nos dois lados, apoiada pela base de dados relacional. 

**Cliente Móvel:** No cliente móvel (Flutter/Dart), separámos os ficheiros por domínio (player, store e shared) para manter o projeto fácil de manter. Os ecrãs e widgets funcionam como Views, os controladores gerem o estado da interface e a camada de serviços trata das chamadas HTTP/JSON à API, lendo o endereço do servidor a partir do ficheiro .env (API_BASE_URL). O mapa interativo é renderizado com o pacote flutter_map. 

**Servidor REST:** No servidor (Node.js + Express 5), dividimos o código em routes (definição dos caminhos), controllers (lógica de negócio, validações e regras anti-fraude nas estatísticas) e models (acesso à base de dados com queries SQL parametrizadas). 

**Base de Dados:** A persistência fica no MySQL 8 (motor InnoDB), na versão 2.5 da tcmatcher_db. Usámos transações, chaves estrangeiras compostas para garantir que um utilizador não pode ser jogador e loja ao mesmo tempo, tabelas de referência em vez de ENUMs e índices pensados para as pesquisas mais frequentes (mapa, chat e notificações). 

**Segurança e Privacidade:** Para proteger as contas e os dados dos utilizadores, as palavras-passe são guardadas com hash bcrypt, as coordenadas enviadas para o mapa (player_locations) são sempre aproximadas, os convites por QR Code usam hash SHA-256 (join_token_hash) e os emails não são expostos em listagens públicas. Para cumprir o RGPD, todos os dados usados durante o desenvolvimento e testes são fictícios. 

### **7.4. Tecnologias Utilizadas** 

|**Área**|**Tecnologias e Ferramentas**|
|---|---|
|**Aplicação Móvel**|Flutter, Dart, pacotes http, flutter_dotenv, flutter_map e gestão de estado local.|
|**Servidor / API REST**|Node.js, Express 5, cors, dotenv, bcrypt e driver MySQL.|
|**Base de Dados**|MySQL 8 (InnoDB, utf8mb4), MySQL Workbench e scripts SQL (create.sql, seed.sql,<br>populate.sql, upgrade.sql).|
|**Design e Protótipos**|Figma (Design System, guia de estilos e protótipos interativos).|
|**Controlo de Versões e Gestão**|Git, GitHub (código e documentação em Markdown) e GitHub Projects.|



Universidade Europeia / IADE - Licenciatura em Engenharia Informática   |   Página 4 de 12 

TCMatcher - Relatório Final (Entrega 3) | Grupo 02 

### **7.5. Versão Atualizada dos Casos de Utilização** 

Ao longo do semestre fomos afinando os casos de utilização com base no que ouvimos dos jogadores e na evolução da base de dados até à versão 2.5. Os três fluxos principais ficaram definidos assim: 

#### **Guião 1 (Core) - Encontrar, Desafiar e Registar uma Partida:** Ator: Jogador de TCG (PLAYER). 

**1.** O utilizador abre o TCMatcher e faz login no telemóvel. 

**2.** No ecrã principal (Mapa/Descobrir), ativa a disponibilidade (AVAILABLE_TO_PLAY), escolhe o jogo (por exemplo, Magic: The Gathering ou One Piece TCG) e indica o estilo que procura (Casual, Competitivo ou Qualquer). 

**3.** O mapa mostra os jogadores compatíveis dentro do raio escolhido (com localização aproximada) e as lojas locais mais próximas. 

**4.** Ao tocar num adversário, vê o perfil público, o nível de experiência e as estatísticas da semana (partidas jogadas, vitórias e win rate). 

**5.** Envia um desafio direto, ou cria uma mesa com QR Code (1x1 ou multiplayer), e combina os últimos detalhes pelo chat direto ou pelo chat da partida. 

**6.** No fim do jogo presencial, os participantes registam quem ganhou (ou se houve empate) num prazo de 24 horas. Quando todos confirmam, o resultado fica validado, as estatísticas semanais atualizam e os jogadores podem avaliar o desportivismo uns dos outros (0 a 5 estrelas e comentário). 

- **Guião 2 - Gestão de Perfil Comercial e Torneios por uma Loja:** Ator: Gestor da Loja (STORE). 

**1.** O gestor entra na conta STORE (ligada a uma loja no mapa OSM/Google Maps) e abre o Painel da Loja. 

**2.** Na área de Eventos, escolhe "Criar Torneio" e preenche o tipo (OFFICIAL ou CASUAL), jogo TCG, título, descrição, data e hora, número máximo de vagas e taxa de inscrição. 

**3.** Assim que é publicado, o torneio aparece no mapa e no calendário dos jogadores da zona. 

**4.** Os jogadores inscrevem-se, o gestor acompanha a lista, faz o check-in no dia do evento e, no final, regista as classificações (placement), o que desbloqueia a avaliação da loja para quem participou. 

- **Guião 3 - Conexões, Comunidades Locais e Contra-Propostas:** Ator: Jogador de TCG ou Loja (PLAYER / STORE). 

**1.** Um utilizador cria ou entra numa comunidade local dedicada a um jogo (pode ser pública ou privada, com aprovação de pedidos de entrada pelo criador). 

**2.** Dentro da comunidade, os membros conversam em canais por tema (como General, Commander ou Trocas), com contagem automática de mensagens por ler. 

**3.** Quando recebe um convite de partida ou pedido de conexão (user_connections), o jogador pode aceitar, recusar ou sugerir outra hora através das mensagens diretas, sem precisar de sair da app. 

**4.** Os eventos importantes (novos pedidos, desafios, torneios e avaliações) aparecem na área de notificações. 

Universidade Europeia / IADE - Licenciatura em Engenharia Informática   |   Página 5 de 12 

TCMatcher - Relatório Final (Entrega 3) | Grupo 02 

### **7.6. Versão Atualizada do Diagrama de Classes** 

O diagrama abaixo representa o modelo de classes e de dados da versão final (v2.5) da tcmatcher_db. Mostra a herança da superclasse User para Player e Store, bem como as ligações com a localização, partidas 1x1 e multiplayer, torneios, avaliações, mensagens, notificações e comunidades. 



<!-- Start of picture text -->
TCMatcher - DIAGRAMA DE CLASSES / MODELO DE DADOS v2.5<br>Modelo Entidade-Relação & Diagrama de Classes UML (tcmatcher_db • InnoDB)<br>ChatMessage<br>int id (PK)<br>N int receiver_id (FK → User) int sender_id (FK → User)<br>String content<br>DateTime sent_at<br>int id (PK)User envia /recebe markAsRead()Boolean is_read<br>String name<br>String username UserConnection<br>String email<br>String avatar_url int id (PK)<br>String passwordint account_type_id (FK)Decimal latitude conexões N int requester_id (FK→ User)int addressee_id (FK → User)int status_id (FK)<br>Decimal longitude DateTime created_at<br>DateTime created_at DateTime updated_at<br>login()updateLocation() recebe Notification<br>int id (PK)<br>int user_id (FK → User)<br>N int type_id (FK)<br>String title<br>-extends extends String subtitle<br>String action_type<br>int reference_id<br>Boolean is_read<br>Player Store DateTime created_at<br>int user_id (PK, FK → User) int user_id (PK, FK → User)<br>PlayerLocation int account_type_id (= 1) int account_type_id (= 2)<br>int experience_level_id (FK) Srg   g  ap) StoresMap<br>String gameDouble latint user_id (PK, FK)Double lon 1 localização Float visibility_radius_kmBoolean is_visibleString bio String phoneString store_nameString opening_hoursString address 0..1 String countrySrigaee eypeString id (PK)<br>Boolean is_readyStrng eee modeDateTime updated_atint play_style_id (FK) Date stats_week_startint weekly_matches_countint weekly_win_rateint weekly_wins_count String websiteString banner_urlString bioint tables_count String nameSeing SryString addressString phoneString postal_code<br>matchWithPlayers()2 Creaeoogmntl)Srng selus Decimal lonString websiteSing"eno SursDecimal lat<br>1 1<br>disputa (Player1 vs Player2...)<br>N inscreve-se -recebe<br>MatchParticipant<br>int match_id (PK, FK → Match) StoreRating<br>int user_id (PK, FK → Player)int status_id (FK) organiza int id (PK)<br>DateTime abandoned_atDateTime joined_at N Inrr  r  yer)<br>Boolean reported_drawint reported_winner_id (FK) int starsint tournament_id (FK → Tournament)<br>DateTime reported_atint result_id (FK) DateTime updated_atDateTime created_atString comment<br>N N<br>Match Tournament avalia<br>int id (PK)int game_id (FK → TcgGame)int status_id (FK)int format_id (FK)int origin_id (FK) int rater_id (PK, FK→ Player)int match_id (PK, FK)MatchRating int game_id (FK → TcgGame)int id (PK)int organizer_id (FK → User)String titleint type_id (FK)<br>int created_by (FK→ Player)Boolean counts_for-statsint winner_id (FK → Player)Boolean is_drawBoolean is_competitiveint rematch_of_id (FK) String commentDateTime created_atirtstars DateTime start_timeString location_nameString descriptionint max_slotsDecimal longitudeDateTime end_timeDecimal latitude Community<br>DateTimejoin_token_expires_atDateTime report_deadline_atDateTime invite_expires_atString join_token_hashDateTime started_atDateTime created_atDateTime finished_atDateTime resolved_at 1 NDateTime sent_at int id (PK) int match_id (FK)HnJt r  er   yer)String contentMatchMessage checkInPlayer()String statusDateTime finished_atDecimal entry_feeDecimal entry_feeBoolean is_privateString invite_token DateTime created_atBoolean is_privateint id (PK)int owner_id (FK → User)String descriptionString icon_urlng  ge me)String name<br>confirmResult() 1 DateTime updated_at<br>N<br>referente a joga-se possui participante<br>N<br>TcgGame TournamentRegistration TournamentParticipant CommunityMember<br>N..N int id (PK) int id (PK) int id (PK) int id (PK)<br>String name int tourmament_id (FK → Toumament) int toumament_id (FK) int community_id (FK)<br>String description DateTime registered_atint user_id (FK → Player) Inteem ent String roleint user_id (FK)<br>Boolean is_checked_in DateTime joined_at DateTime joined_at<br>dedicada a<br><!-- End of picture text -->

_Figura 1 - Diagrama de Classes / Modelo de Dados atualizado do TCMatcher (v2.5)._ 

Universidade Europeia / IADE - Licenciatura em Engenharia Informática   |   Página 6 de 12 

TCMatcher - Relatório Final (Entrega 3) | Grupo 02 

### **7.7. Versão Atualizada do Dicionário de Dados (Modelo ERM-II v2.5)** 

A base de dados tcmatcher_db segue o Modelo Entidade-Relação Estendido (ERM-II) e corre em MySQL (motor InnoDB, codificação utf8mb4_unicode_ci). Na versão 2.5 tomámos duas decisões importantes de modelação: remover todos os ENUMs (passando os valores fixos para tabelas de referência com IDs explícitos) e corrigir a especialização de utilizadores diretamente no esquema. 

Assim, a tabela users guarda apenas os dados comuns a todas as contas. As subclasses players (account_type_id = 1) e stores (account_type_id = 2) herdam a chave primária (user_id) e têm uma coluna gerada (STORED) com o discriminante fixo, ligada a users(id, account_type_id) por chave estrangeira composta. Com isto, a própria base de dados impede que a mesma conta seja jogador e loja ao mesmo tempo, enquanto os administradores (account_type_id = 3) ficam apenas em users (especialização disjunta e parcial). Todas as tabelas que só fazem sentido para jogadores apontam diretamente para players(user_id), e as avaliações de lojas apontam para stores(user_id). 

Resumo das 25 tabelas operacionais da base de dados: 

|**Tabela**|**Chave Primária / FKs Principais**|**Atributos Principais e Regras**|
|---|---|---|
|**users**|PK: id<br>FK: account_type_id -> account_types(id)|name, username (UNIQUE), email (UNIQUE), avatar_url, password<br>(hash bcrypt), latitude, longitude, created_at. Tem UNIQUE (id,<br>account_type_id) para suportar as subclasses.|
|**players**|PK: user_id<br>FK: (user_id, account_type_id) -> users<br>FK: experience_level_id,<br>presence_status_id|Subclasse de jogadores (account_type_id = 1 STORED). bio,<br>is_visible (default 1), visibility_radius_km (default 5.00),<br>weekly_matches_count, weekly_wins_count, weekly_win_rate,<br>stats_week_start.|
|**stores**|PK: user_id<br>FK: (user_id, account_type_id) -> users<br>FK: store_map_id -> stores_map(id)|Subclasse de lojas (account_type_id = 2 STORED). store_name,<br>address, phone, opening_hours, bio, banner_url, website,<br>tables_count, google_place_id (UNIQUE), status ('pending' |<br>'approved' | 'rejected').|
|**stores_map**|PK: id (VARCHAR 100, ex.: node/OSM)|Catálogo de lojas importadas do OpenStreetMap: country,<br>element_type, name, city, address, postal_code, phone, website,<br>opening_hours, lat, lon. Índice em country.|
|**tcg_games**|PK: id (INT AUTO_INCREMENT)|Lista de jogos suportados na plataforma: name (UNIQUE),<br>description.|
|**player_games**|PK: (user_id, game_id)<br>FK: user_id -> players; game_id -><br>tcg_games|Ligação N:M entre jogadores e os seus jogos favoritos (ON DELETE<br>CASCADE).|
|**player_locations**|PK: user_id<br>FK: user_id -> players; play_style_id -><br>play_styles|Posição aproximada para aparecer no mapa: lat, lon, game,<br>presence_mode, play_style_id (default 3 = ANY), is_ready,<br>updated_at.|
|**game_formats**|PK: id<br>FK: game_id -> tcg_games(id)|Formatos de cada jogo (ex.: Standard, Commander): code, name,<br>min_players, max_players. UNIQUE (game_id, code) e CHECK<br>(min_players >= 2 AND max_players >= min_players).|
|**matches**|PK: id<br>FK: game_id, format_id, status_id,<br>origin_id, created_by, winner_id,<br>suggested_store_id, rematch_of_id|Partidas 1x1 ou multiplayer: is_competitive, is_draw,<br>counts_for_stats (controlo anti-fraude), join_token_hash (SHA-256<br>UNIQUE para QR), datas de ciclo de vida (created_at,<br>invite_expires_at, started_at, finished_at, report_deadline_at,<br>resolved_at).|
|**match_participants**|PK: (match_id, user_id)<br>FK: match_id, user_id, status_id,<br>reported_winner_id, result_id|Jogadores de cada partida e respetivo reporte de resultado:<br>joined_at, abandoned_at (desistência conta como derrota),<br>reported_winner_id, reported_draw, reported_at, result_id<br>(WIN/LOSS/DRAW).|
||PK: (match_id, rater_id, rated_id)|Avaliação de desportivismo entre participantes da mesma partida:|
|**match_ratings**|FK: match_id; rater_id -> players;<br>rated_id -> players|stars (CHECK BETWEEN 0 AND 5), comment (até 300 carateres),<br>created_at.|



Universidade Europeia / IADE - Licenciatura em Engenharia Informática   |   Página 7 de 12 

TCMatcher - Relatório Final (Entrega 3) | Grupo 02 

|**Tabela**<br>**match_messages**|**Chave Primária / FKs Principais**<br>PK: id<br>FK: match_id -> matches; sender_id -><br>players|**Atributos Principais e Regras**<br>Chat de grupo de uma partida (muito útil em mesas multiplayer de<br>Commander): content, sent_at.|
|---|---|---|
|**tournaments**|PK: id<br>FK: organizer_id -> users; type_id -><br>tournament_types; game_id -><br>tcg_games|Torneios oficiais ou casuais: title, description, location_name,<br>latitude, longitude, start_time, end_time, max_slots (default 16),<br>entry_fee, is_private, status ('OPEN' | 'FINISHED'), finished_at,<br>invite_token (UNIQUE).|
|**tournament_registrations**|PK: id | UNIQUE (tournament_id,<br>user_id)<br>FK: tournament_id -> tournaments;<br>user_id -> players|Inscrições num torneio e controlo de check-in presencial:<br>registered_at, is_checked_in.|
|**tournament_participants**|PK: id | UNIQUE (tournament_id,<br>user_id)<br>FK: tournament_id -> tournaments;<br>user_id -> players|Participação efetiva no torneio e classificação final: placement (1.º,<br>2.º, etc.), joined_at.|
|**store_ratings**|PK: id | UNIQUE (store_user_id, rater_id)<br>FK: store_user_id -> stores; rater_id -><br>players; tournament_id -> tournaments|Avaliações de lojas feitas por quem jogou lá um torneio: stars<br>(CHECK BETWEEN 0 AND 5), comment, created_at, updated_at.|
||PK: id|Mensagens diretas (DM) entre utilizadores: content, sent_at,|
|**chat_messages**|FK: sender_id -> users; receiver_id -><br>users|is_read. Índices em (sender_id, receiver_id, sent_at) e (receiver_id,<br>is_read).|
|**user_connections**|PK: id<br>FK: requester_id -> users; addressee_id -<br>> users; status_id -> connection_statuses|Pedidos e relações de amizade/conexão entre contas: status_id<br>(PENDING, ACCEPTED, DECLINED), created_at, updated_at.|
|**notifications**|PK: id<br>FK: user_id -> users; type_id -><br>notification_types|Notificações dentro da app: title, subtitle, action_type,<br>reference_id, is_read, created_at.|
|**communities**|PK: id<br>FK: owner_id -> users; game_id -><br>tcg_games|Comunidades criadas por jogadores ou lojas: name, description,<br>icon_url, is_private, created_at, updated_at.|
|**community_members**|PK: id | UNIQUE (community_id, user_id)<br>FK: community_id -> communities;<br>user_id -> users|Membros de cada comunidade: role ('OWNER' | 'MEMBER'),<br>joined_at.|
|**community_join_requests**|PK: id | UNIQUE (community_id, user_id)<br>FK: community_id -> communities;<br>user_id -> users|Pedidos de entrada em comunidades privadas à espera de resposta<br>do criador: status ('PENDING' | 'APPROVED' | 'REJECTED'),<br>created_at, updated_at.|
|**community_channels**|PK: id<br>FK: community_id -> communities;<br>created_by -> users|Canais de conversa dentro de uma comunidade: name, category<br>(default 'General'), created_at.|
|**community_channel_messa**<br>**ges**|PK: id<br>FK: channel_id -> community_channels;<br>sender_id -> users|Mensagens enviadas num canal: content, sent_at. Índice em<br>(channel_id, sent_at).|
|**community_channel_reads**|PK: (channel_id, user_id)<br>FK: channel_id -> community_channels;<br>user_id -> users|Guarda a última hora de leitura de cada utilizador num canal<br>(last_read_at) para calcular mensagens não lidas.|



A estas 25 tabelas operacionais juntam-se 11 tabelas de referência (lookup tables) que substituem os ENUMs. Todas têm chave primária TINYINT UNSIGNED, um código único (code) e um nome legível (name): account_types, experience_levels, tournament_types (com a flag requires_store), connection_statuses, presence_statuses, notification_types, play_styles, match_statuses, match_participant_statuses, match_origins e match_results. 

Universidade Europeia / IADE - Licenciatura em Engenharia Informática   |   Página 8 de 12 

TCMatcher - Relatório Final (Entrega 3) | Grupo 02 

### **7.8. Versão Atualizada do Guia de Dados (Base de Dados Exemplo)** 

Para facilitar a instalação e manter toda a equipa sincronizada, organizámos a base de dados em quatro ficheiros SQL no repositório GitHub (pasta Base_Dados). Todos os registos de teste são inventados, cumprindo o RGPD: 

|**Ficheiro SQL**|**O que Faz e Quando Correr**|
|---|---|
|**create.sql**|Cria do zero a base de dados tcmatcher_db (utf8mb4, InnoDB) com as 36 tabelas (25 operacionais + 11 de<br>referência), chaves estrangeiras, validações CHECK/UNIQUE e índices.|
|**seed.sql**|Carrega os dados base obrigatórios com INSERT IGNORE (tipos de conta, níveis de experiência, estados, os 4<br>TCG e os 10 formatos). Corre logo a seguir ao create.sql e pode ser repetido sem duplicar linhas.|
|**populate.sql**|Insere um conjunto coerente de dados de teste (jogadores e lojas fictícias no Porto, Lisboa e Coimbra, com<br>perfis e jogos favoritos) para testar o mapa e o matchmaking.|
|**upgrade.sql**|Atualiza bases de dados já existentes até à versão 2.5 sem apagar dados, recorrendo a procedimentos<br>temporários que só aplicam o que ainda faltar.|



Dados de referência inseridos pelo seed.sql: 

|**Tabela de Referência**|**Registos Inseridos (ID = Código / Nome)**|
|---|---|
|**account_types (3)**|1 = PLAYER, 2 = STORE, 3 = ADMIN|
|**experience_levels (3)**|1 = BEGINNER, 2 = CASUAL, 3 = COMPETITIVE|
|**presence_statuses (3)**|1 = ONLINE, 2 = AVAILABLE_TO_PLAY, 3 = OFFLINE|
|**play_styles (3)**|1 = CASUAL, 2 = COMPETITIVE, 3 = ANY|
|**tournament_types (2)**|1 = OFFICIAL (requires_store = 1), 2 = CASUAL (requires_store = 0)|
|**connection_statuses (3)**|1 = PENDING, 2 = ACCEPTED, 3 = DECLINED|
|**notification_types (5)**|1 = GENERAL, 2 = CONNECTION, 3 = MATCH, 4 = TOURNAMENT, 5 = REVIEW|
|**tcg_games (4)**|1 = Magic: The Gathering, 2 = Pokémon, 3 = One Piece, 4 = Yu-Gi-Oh!|
|**game_formats (10)**|Magic: Standard, Pioneer, Modern, Pauper, Draft (2-2) e Commander (2-6); Pokémon: Standard,<br>Expanded (2-2); One Piece: Standard (2-2); Yu-Gi-Oh!: Advanced (2-2).|
|**match_statuses (8)**|1 = PENDING, 2 = IN_PROGRESS, 3 = AWAITING_RESULTS, 4 = CONFIRMED, 5 = DISPUTED, 6 =<br>UNCONFIRMED, 7 = CANCELLED, 8 = EXPIRED|
|**match_participant_statuses (5)**|1 = INVITED, 2 = ACCEPTED, 3 = DECLINED, 4 = LEFT, 5 = ABANDONED|
|**match_origins (4) e match_results**<br>**(3)**|Origens: 1 = CHALLENGE, 2 = QR_CODE, 3 = SEARCH, 4 = REMATCH.<br>Resultados: 1 = WIN, 2 = LOSS, 3 = DRAW.|



Dados fictícios de teste carregados pelo populate.sql: 

|**Conjunto de Teste**|**Quantidade**|**O que Simula**|
|---|---|---|
|**Jogadores (users + players)**|6 registos (IDs 1-6)|Contas distribuídas pelo Porto (João Silva, Maria Santos, Beatriz Lima),<br>Lisboa (Carlos Ferreira, Ana Rodrigues) e Coimbra (Diogo Costa), com vários<br>níveis de experiência e estados de presença.|
|||Cada jogador de teste tem 2 jogos associados entre Magic, Pokémon, One|
|**Jogos Favoritos (player_games)**|12 associações|Piece e Yu-Gi-Oh!, o que permite testar os filtros de compatibilidade no<br>mapa.|
|**Lojas Parceiras (users + stores)**|3 registos (IDs 7-9)|Arena TCG Porto, Magic Center Lisboa e Coimbra Card Haven, todas<br>aprovadas ('approved'), com morada, telefone, horário e coordenadas no<br>mapa.|



Universidade Europeia / IADE - Licenciatura em Engenharia Informática   |   Página 9 de 12 

TCMatcher - Relatório Final (Entrega 3) | Grupo 02 

### **7.9. Documentação REST** 

A documentação completa da API REST segue o formato indicado no briefing (Bocoup, s.d.) e está disponível no repositório GitHub em https://github.com/Bodinthekid/TCMatcher (pasta Documentos). Em ambiente local, a API responde em http://<IP do servidor>:3000, sempre em formato JSON. Abaixo ficam resumidos os endpoints principais: 

|**Endpoint**|**Método**|**Descrição e Códigos de Resposta**|
|---|---|---|
|**/**|GET|Confirma se o servidor da API está online (health check).|
|**/api/users/register**|POST|Cria uma conta PLAYER ou STORE (name, email, password e dados da subclasse).<br>Respostas: 201, 400, 409, 500.|
|**/api/users/login**|POST|Inicia sessão verificando email e password com bcrypt. Respostas: 200, 400, 401,<br>500.|
|**/api/stores**|GET|Devolve a lista de lojas aprovadas com morada, contacto, horário, perfil e<br>coordenadas. Respostas: 200, 500.|
|**/api/stores/user/:userId**|GET|Vai buscar os dados comerciais da loja ligada a um utilizador específico.<br>Respostas: 200, 404, 500.|
|**/api/tournaments**|GET / POST|Lista os torneios disponíveis e permite criar novos eventos (oficiais para lojas, ou<br>casuais).|
|**/api/players/nearby**|GET|Devolve jogadores disponíveis dentro do raio definido, filtrados por jogo e estilo.|
|**/api/matches**|GET / POST|Gere partidas (desafio, pesquisa ou QR Code), adesão de participantes,<br>confirmação de resultados e avaliações.|
|**/api/messages**|GET / POST|Consulta o histórico e envia mensagens diretas entre utilizadores.|
|**/api/communities**|GET / POST|Gere comunidades locais, pedidos de adesão, canais de conversa e mensagens.|



### **7.10. Manual do Utilizador** 

O Manual do Utilizador completo, com capturas de ecrã de cada passo, encontra-se na pasta Documentos do repositório em https://github.com/Bodinthekid/TCMatcher. De forma resumida, a app divide-se em quatro grandes fluxos: 

**1. Registo e Login:** criação de conta como Jogador ou Loja, escolha dos jogos favoritos e início de sessão. 

**2. Mapa e Disponibilidade:** ativação do estado "Disponível para jogar", escolha do estilo e do raio de procura, filtro por TCG e exploração dos pins de jogadores e lojas no mapa. 

**3. Matchmaking, Chat e Histórico:** consulta de perfis, envio de convites ou leitura de QR Code para iniciar mesas, conversa por mensagens diretas ou comunidades, confirmação de resultados e avaliações. 

**4. Torneios e Painel da Loja:** consulta e inscrição em torneios e avaliação de lojas para jogadores; gestão da página da loja, criação de eventos, check-in e registo de classificações para gestores. 

## **8. Planeamento e Calendarização Final** 

Gerimos o projeto de forma iterativa no GitHub Projects, acompanhando as três entregas do semestre com sprints de duas semanas para desenvolvimento, testes e documentação até à entrega final a 11 de dezembro de 2026. 

|**Fase / Sprint**|**Período**|**Principais Tarefas Realizadas**|**Estado**|
|---|---|---|---|
|**Entrega 1**|Setembro -<br>02/10/2026|Proposta inicial, estudo de mercado, primeiros guiões, mockups no<br>Figma e plano de trabalhos.|Concluído|



Universidade Europeia / IADE - Licenciatura em Engenharia Informática   |   Página 10 de 12 

TCMatcher - Relatório Final (Entrega 3) | Grupo 02 

|**Fase / Sprint**|**Período**|**Principais Tarefas Realizadas**|**Estado**|
|---|---|---|---|
|**Entrega 2**|Outubro -<br>06/11/2026|Questionários e personas, avaliação heurística, API de login/registo,<br>ecrãs iniciais, mapa na app, primeira versão da BD e relatório<br>intermédio.|Concluído|
|**Sprint 3**|09/11 - 22/11/2026|Apresentação da 2.ª entrega; estado de disponibilidade e pedidos de<br>jogo; melhorias de segurança (bcrypt e validações); integração dos ecrãs<br>de loja.|Concluído|
|**Sprint 4**|23/11 - 06/12/2026|Atualização da base de dados para a v2.5 (partidas multiplayer,<br>comunidades, avaliações e especialização ERM); torneios e inscrições<br>completos; chat; testes de usabilidade com 3 participantes.|Concluído|
|**Entrega 3 (Final)**|01/12 - 11/12/2026|Manual do utilizador, Dicionário e Guia de Dados atualizados, diagrama<br>de classes v2.5, poster, vídeo de demonstração (máx. 3 min),<br>apresentação e relatório final.|Concluído|



## **9. Auto-Avaliação e Comparação com a Proposta Inicial** 

Ao comparar a proposta inicial da Entrega 1 com aquilo que estamos a entregar agora, nota-se que o projeto cresceu bastante e ajustou-se ao que realmente fazia sentido para os utilizadores, tanto na experiência da app como na estrutura do servidor e da base de dados. 

### **9.1. O que Mudou ou Foi Acrescentado face à Proposta Inicial** 

Quando fizemos os questionários em Interfaces e Usabilidade, percebemos rapidamente que as maiores dores de cabeça dos jogadores eram as desmarcações e o desequilíbrio entre baralhos. Por isso, demos muito mais peso à escolha do estilo de jogo (casual vs. competitivo), aos filtros no mapa e à possibilidade de propor outro horário diretamente nas mensagens, algo que na primeira proposta quase não estava detalhado. 

Na parte técnica, a base de dados acabou por ir bastante além do esquema inicial. Chegámos à versão 2.5 com suporte para mesas multiplayer (como Commander, de 2 a 6 jogadores), entrada em partidas por QR Code, confirmação de resultados por consenso com prazo de 24 horas, registo de desistências, estatísticas semanais, avaliações de jogadores e de lojas (0 a 5 estrelas), perfis de loja ligados ao OpenStreetMap e ao Google Maps e comunidades organizadas por canais. 

Também corrigimos pontos importantes de segurança e modelação após a versão alfa: passámos a encriptar as passwords com bcrypt, escondemos emails das respostas públicas, trocámos todos os ENUMs por tabelas de referência e aplicámos a especialização disjunta e parcial entre users, players e stores. Por fim, arrumámos o repositório GitHub segundo a estrutura pedida no briefing, incluindo um script upgrade.sql para ninguém perder dados entre atualizações. 

### **9.2. O que Ficou de Fora (Trabalho Futuro)** 

- **Deteção passiva em segundo plano:** na proposta inicial tínhamos pensado em avisar quando dois jogadores se cruzassem na rua em segundo plano. Acabámos por deixar essa ideia de lado porque ninguém nos questionários a considerou prioritária, além de exigir permissões permanentes de GPS e gastar bastante bateria. Fica como melhoria futura. 

- **HTTPS em produção e sessões JWT:** durante o semestre o servidor correu em rede local sobre HTTP (porta 3000), o que chegou bem para desenvolvimento e demonstração. Num ambiente real em produção, o próximo passo seria colocar a API na nuvem com HTTPS/TLS e autenticação completa com tokens JWT. 

- **Notificações push nativas:** a base de dados já guarda notificações estruturadas dentro da app (tabela notifications), mas o envio de alertas push nativos para o telemóvel (por exemplo, com Firebase Cloud Messaging) e avisos por geofencing ficaram para uma fase seguinte. 

Universidade Europeia / IADE - Licenciatura em Engenharia Informática   |   Página 11 de 12 

TCMatcher - Relatório Final (Entrega 3) | Grupo 02 

### **9.3. Balanço Global** 

Construir o TCMatcher obrigou-nos a ligar várias peças que normalmente estudamos em separado: Flutter no mobile, Node.js na API, MySQL bem estruturado, design de interfaces, matemática discreta e gestão de versões em equipa no GitHub. Tivemos de cortar o que não fazia sentido para cumprir os prazos do semestre, mas fechamos o projeto com uma aplicação funcional, coerente e pensada para problemas reais de quem joga TCG e de quem gere lojas locais. 

## **10. Bibliografia** 

**1.** BANDAI. (s.d.). BANDAI TCG+ [App]. App Store. https://apps.apple.com/app/id1599299476 

**2.** Bocoup. (s.d.). Documenting your API. https://bocoup.com/blog/documenting-your-api 

**3.** Grupo 02. (2026). TCMatcher: Estratégia UX, investigação, avaliação heurística e requisitos (Interfaces e Usabilidade, Fase 1). Universidade Europeia / IADE. 

**4.** Wizards of the Coast. (s.d.). Magic: The Gathering Companion [App]. App Store. https://apps.apple.com/us/app/magicthe-gathering-companion/id1455161962 

Universidade Europeia / IADE - Licenciatura em Engenharia Informática   |   Página 12 de 12 

