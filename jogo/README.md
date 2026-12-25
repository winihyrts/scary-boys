# Scary Boys — o jogo

Jogo cooperativo de masmorras para PC, de 1 a 4 jogadores, com os nove Scary Boys.
Feito no **Godot 4.6** (gratuito) em GDScript.

## Como abrir e jogar

1. Baixe o **Godot 4.6** (versão padrão, não a ".NET") em https://godotengine.org/download
2. Abra o Godot, clique em **Importar** e escolha o arquivo `jogo/project.godot`.
3. Aperte **F5** (ou o botão ▶) para jogar.

Para gerar um `.exe` e mandar para os amigos: no Godot, **Projeto › Exportar › Windows Desktop › Exportar projeto**
(o preset já vem pronto em `export_presets.cfg`, com tudo dentro de um `.exe` só).
Na primeira vez, o Godot pede para baixar os "modelos de exportação". Basta aceitar.
Pela linha de comando: `godot --headless --export-release "Windows Desktop" ../build/ScaryBoys.exe`.

## Controles

| Ação | Tecla |
|---|---|
| Andar | W A S D |
| Mirar | Mouse (trava sozinho no monstro mais perto do cursor) |
| Atacar | Clique esquerdo (segure para continuar batendo) |
| Rolar (desvia de golpes) | Espaço |
| Habilidade normal 1 | Q |
| Habilidade normal 2 | R |
| Habilidade forte | E |
| Melhorias (gastar pontos de nível) | Tab ou U (depois 1, 2, 3 ou clique no +) |
| Equipamentos | I |
| Pausa (e volume dos efeitos e da música) | Esc |

Para levantar um amigo caído, fique perto dele por 3 segundos. Se todos caírem, a missão falha.

## Santuário da SB (ilha entre as missões)

Depois de escolher o herói no menu (Jogar ou Criar sala), o grupo vai para o **Santuário da SB**, uma ilha pequena de dia (botão "Entrar no Santuário da SB").
Chegue perto de algo e aperte **[F]**:

| Estação | O que faz |
|---|---|
| Mesa de Mapas | abre o mapa do mundo; o anfitrião escolhe o capítulo e começa |
| Vestiário | troca de herói (todo mundo volta para a fogueira com a troca) |
| Fogueira | chamar amigos: abre a sala (se estava sozinho) e mostra o IP |
| Totem do Treino | liga/desliga recarga rápida das habilidades (só no Santuário) |
| Bonecos de Treino (5) | 25 de vida, não andam nem atacam; quando a vida zera caem e renascem 2 s depois (sem XP); mostram o dano total e por segundo |
| Espaços Reservados 1 a 5 | cercados vazios para as próximas novidades |

- Amigos podem entrar enquanto o grupo está no Santuário (na missão, não).
- Ao terminar uma missão, "Voltar ao Santuário da SB".
- Nada feito no Santuário conta nas Estatísticas (tempo, dano, golpes, habilidades, bonecos).
- Mapa: `Data.ACAMPAMENTO` (scripts/autoload/data.gd), índice -1. Símbolos: S início, 1 mesa, 2 vestiário, 3 fogueira, 4 boneco, 5 espaço reservado, 6 totem.
- Cenário e estações: scripts/acampamento.gd.

## Dificuldades (cada capítulo)

Médio → Difícil → Pesadelo → Assustador. Cada uma só abre ao vencer a anterior **naquele capítulo**; vencer o Médio abre o próximo capítulo. O anfitrião escolhe no Mapa (Mesa de Mapas do Santuário); valem as dificuldades que ele abriu. Salvo em progresso.json ("dificuldades": capítulo → maior vencida). Tabela em `Data.DIFICULDADES`:

| | Médio | Difícil | Pesadelo | Assustador |
|---|---|---|---|---|
| Quantidade de monstros | ×1 | ×1,5 | ×2 | ×2,5 |
| Vida dos monstros | ×1 | ×1,5 | ×2,2 | ×3,5 |
| Dano dos monstros | ×1 | ×1,5 | ×2 | ×2,5 |
| Chefe: vida / dano | ×1 | ×1,6 / ×2 | ×2,5 / ×2,5 | ×4 / ×3 |
| Moedas e XP | ×1 | ×1,5 | ×2 | ×3 |
| Itens (monstros e baús) | ×1 | ×0,75 | ×0,5 | ×0,3 |
| Comida e cura | ×1 | ×0,8 | ×0,6 | ×0,4 |

A primeira vitória em cada dificuldade paga as moedas em dobro. Cada inimigo sabe a dificuldade (`enemy.dificuldade`): é aí que entram as mecânicas novas dos chefes por dificuldade. Foto: modo `fotos_dificuldade`.

## Menu do herói (Tab, dentro da partida)

Um menu só (scripts/ui/painel_melhorias.gd) com tudo: **Melhorias** à esquerda (pontos, + e teclas 1–7), o **retrato do herói no meio com os 7 espaços de equipamento em volta**, e a **Bolsa** à direita. Clicar num espaço filtra a bolsa só com as peças dele (da mais rara para a mais comum); clicar numa peça mostra os detalhes com Equipar / Jogar fora (ou Tirar, se for a vestida). A tecla I não é mais usada. O jogo não pausa (é cooperativo); só o ataque fica travado. Foto: modo `fotos_tab`.

## Teclas configuráveis

Configurações › Controles: cada habilidade (Dano Q, Defesa R, Controle E), Rolar (Espaço), Usar (F) e o Menu do herói (Tab) pode trocar de tecla. O padrão continua o de sempre; só muda se o jogador quiser. Tecla repetida troca de lugar com a outra; Esc, F1, WASD e setas são fixas. "Restaurar padrão" volta tudo. Salvo em user://config.cfg (seção controles). A HUD, os ícones e os avisos mostram a tecla escolhida (`Data.key_name`, `Data.slot_key`).

## Moeda Fantasmagórica e Loja

- Moeda base do jogo; compra itens na aba **Loja**.
- **Loja diária** (scripts/loja.gd): uma peça de cada tipo (arma, luva, pulseira, armadura, escudo, bota, colar), com a raridade sorteada (chances provisórias em `CHANCES`: comum 50%, rara 30%, épica 15%, lendária 5%). As ofertas são iguais o dia todo e mudam à meia-noite (hora do computador); cada uma só pode ser comprada uma vez por dia; a peça vai para a bolsa. Preço por raridade: 40 / 100 / 220 / 450, +25% por capítulo vencido.
- Próximo passo (quando os itens próprios de cada herói existirem): entrar na loja, com as raridades altas aparecendo menos.
- O saldo aparece no canto de cima do menu (clique abre a Loja).
- Vencer um capítulo paga: capítulo 1 = 20, e cada capítulo seguinte +10 (capítulo 8 = 90). A **primeira** vitória de cada capítulo paga em dobro.
- Cada jogador guarda as suas (user://progresso.json, campo "moedas"). Números em scripts/autoload/data.gd (MOEDA_BASE, MOEDA_POR_CAPITULO, MOEDA_PRIMEIRA_VEZ).
- Ícone: coloque a arte em assets/ui/moeda_fantasmagorica.png e ela substitui o desenho provisório.

## Menu principal (v15)

A tela inicial tem abas no topo; à direita ficam a versão, **Criar sala**, **Entrar** e a engrenagem de configurações.
- **Jogar:** seu nome, herói atual, próximo capítulo (com o chefe em 3D), progresso e o botão **Continuar**.
- **Heróis:** escolha o herói (fica salvo), veja o modelo girando, a ficha e a passiva.
- **Mapa:** lista de capítulos e mapa do mundo; clique para ver e jogue os liberados.
- **Equipamento:** vista, tire ou jogue fora itens da bolsa.
- **Classes:** Tanque (Devorador, Joelho, Tatame), Dano (Raquetador, Palito) e Controlador (Eclipse, Prompt, Elimar, Mister).
- **Habilidades:** troque o Q (Dano), R (Defesa) e E (Controle), com duas abas: do personagem e universais.
- **Engrenagem:** áudio, tela cheia, guia do Capítulo 1, controles e atualização.
- **Faixa laranja:** aparece embaixo do topo só quando sai versão nova (botão Atualizar).

Jogar sozinho vai direto ao mapa com o herói escolhido. Criar sala e Entrar levam à escolha de heróis do grupo.

## Menu da sala (v10)

1. **Título:** digite seu nome e escolha:
   - Jogar sozinho;
   - Criar sala;
   - Entrar na sala.
2. **Escolha seu herói:**
   - grade com os 9 retratos;
   - vitrine 3D com o modelo girando: arraste pra girar e use os botões Golpe, Técnica, Especial e Rolar pra ver as animações;
   - ficha com o papel, a história e as barras de Vida, Dano, Velocidade, Alcance e Dificuldade;
   - passiva, Q e E, e o nível e o XP do personagem.
3. **Mapa do mundo:**
   - cada capítulo é um lugar com o seu bioma, e o caminho dourado liga os que já estão liberados;
   - clique num lugar pra ver a dificuldade, o nível recomendado, o chefe em 3D e os monstros;
   - os capítulos trancados ficam escuros e com cadeado;
   - quem criou a sala escolhe e clica em **Começar missão** (ou dá clique duplo no lugar).

## Habilidades: escolha 3 (v11)

Na tela de heróis, a ficha mostra a **PASSIVA** e os 3 espaços **[Q] [R] [E]**. Clique num espaço pra trocar:
- **[Q] e [R] (normais):** a técnica do personagem, a **habilidade nova** dele ou uma universal
  (Grito de Guerra, Bomba Caseira, Lanche de Bolso, Pele de Pedra). Escolher a do outro espaço troca as duas.
- **[E] (forte):** o especial do personagem, Chuva de Meteoros ou Fúria Total.
- A escolha fica salva por personagem. Os especiais agora recarregam bem mais rápido (25–35 s em vez de 35–60 s).

Habilidades novas: Devorador **Arroto Trovão**, Palito **Garras Gigantes** (garras crescem, mais dano e bate 40% mais rápido),
Tatame **Kiai**, Eclipse **Corte Lunar**, Raquetador **Smash**, Joelho **Pisão Hidráulico**, Prompt **Rabisco Explosivo**,
Elimar **Copo de Gelo**, Mister **Palestra Motivacional**.

## Atualização automática (v14)

A tela de título mostra a versão no canto. Quando sai uma versão nova no GitHub
(https://github.com/winihyrts/scary-boys), aparece o botão **Atualizar**: o jogo baixa, troca o `.exe` e abre de novo.
O progresso salvo não é tocado. Detalhes e como publicar: `ATUALIZACOES.md` na raiz do projeto.

## Teclas por categoria: Q Dano, R Defesa, E Controle

Cada tecla aceita só habilidades da sua categoria. Não existe mais limite de especial: qualquer habilidade do personagem
(ou universal) pode ser equipada, desde que na tecla certa. A tabela fica em `scripts/kits/categorias.gd`.

## 15 defesas novas (tecla R)

| Devorador | Joelho de Titânio | Mestre do Tatame |
|---|---|---|
| Marmita de Emergência | Blindagem de Placas | Bater no Tatame |
| Barriga de Muralha | Joelheira de Barricada | Professor da Turma |
| Cheiro de Churrasco | Óleo de Junta | Respiração de Faixa |
| Pele de Torresmo | Recarga Hidráulica | Dojo Sagrado |
| Soneca Pós-Almoço | Modo Cofre | Saudação Respeitosa |

O que cada uma faz está na descrição do menu (código em `scripts/kits/defesas.gd`). No F1: `hab r d1`.

## 36 poderes novos do SB-Poderes

O PDF "SB-Poderes" (Oficina de Poderes) tem 6 poderes por personagem: os 2 "V9" já existiam; os **4 "IDEIA"** entraram agora.
Cada um entra na tecla da sua categoria (no menu, origem "SB-Poderes").
Lista completa com o que cada um faz: [`HABILIDADES_SB_PODERES.md`](HABILIDADES_SB_PODERES.md).
- Poderes de "aperte de novo" (Última Fatia, Troca de Sombra, Match Point, Pedido Especial): aperte a mesma tecla de novo na janela.
- Teste rápido: **F1** → `habs` lista tudo (os novos aparecem como p1 a p4), `hab q p1` / `hab e p4` equipa.

## Impacto dos golpes (v14)

Rastro brilhante da arma em arco, monstro pisca branco e "achata" quando apanha, e uma micro-pausa no impacto
(a animação congela por ~0,06 s e a tela dá um tranco leve) para os golpes terem peso.

## 90 habilidades novas para testar (v13)

Cada personagem ganhou as 10 habilidades do PDF da expansão: **7 técnicas** entram como opção no [Q]/[R] e
**3 especiais** no [E] (máx. 1 especial). Todas funcionam no jogo; o grupo escolhe depois quais ficam.
Lista completa com o que cada uma faz: [`HABILIDADES_EXPANSAO.md`](HABILIDADES_EXPANSAO.md).
- Especiais da expansão recarregam 25% mais rápido que no PDF (ex.: 36 s → 27 s).
- Controle (puxar, lançar, derrubar, tontear) vale bem menos contra chefes.
- Teste rápido: **F1** → `habs` lista as 10 do personagem, `hab q 3` / `hab r 5` / `hab e 9` equipa na hora.

## Efeitos e ícones feitos por código (v12)

Sem esperar arte do ChatGPT, o jogo agora desenha sozinho:
- **Efeitos** de todos os golpes que não tinham arte (cerca de 70): explosão, onda de choque, círculo de aviso,
  aura, gelo, rabisco, fumaça e pele de pedra. O tipo sai do nome do efeito (`scripts/efeito_codigo.gd`).
  A Chuva de Meteoros mostra a pedra caindo do céu.
- **Objetos arremessados** em blocos: bomba, bolinha, copo de gelo, shake, pão e lanterna.
- **Ícones das habilidades** no HUD (com a recarga girando e os segundos) e no menu de escolha (`scripts/ui/icone_habilidade.gd`).

Se um dia chegar arte (`assets/efeitos/<nome>.tscn`, `assets/itens/<nome>/`, `assets/ui/habilidades/<id>.png`), ela passa na frente sozinha.

## Tutorial (A Masmorra Esquecida)

A Masmorra Esquecida ensina o jogo em 9 passos. Cada passo termina sozinho quando você faz a ação:
1. andar;
2. atacar (derrubar 2 monstros);
3. rolar;
4. comer;
5. técnica [Q];
6. especial [E];
7. árvore [Tab];
8. equipamentos [I];
9. derrotar o chefe.

Uma seta verde aponta a comida, o baú e o chefe. **Enter** pula a dica. O tutorial liga e desliga no painel do Capítulo 1, no mapa do mundo.

## Níveis, vida e árvore de habilidades

Matar monstro dá XP pro grupo todo. Cada nível:
- **cura tudo**;
- dá **vida máxima** (quanto, depende do personagem);
- dá **+1,5% de dano**;
- dá **1 ponto** para gastar na árvore (**Tab** ou **U** abre a janela; teclas 1–7 gastam).

**Vida de cada personagem** (nível 1 → ganho por nível):

| Personagem | Vida inicial | Por nível |
|---|---|---|
| O Devorador | 30 | +1,2 |
| Mestre do Tatame / Joelho de Titânio | 26 | +1,0 |
| Mister / Elimar | 22 | +0,9 |
| Eclipse / Raquetador | 18 | +0,8 |
| Prompt Supremo | 17 | +0,7 |
| Palito Fantasma | 14 | +0,6 (compensa sendo rápido e com esquiva dupla) |

**Árvore de habilidades** (cada ramo tem um máximo de pontos):

| Ramo | Libera no nível | Por ponto | Máx. |
|---|---|---|---|
| Força | 1 | +8% de dano | 10 |
| Vida | 1 | +3 de vida máxima | 10 |
| Proteção | 1 | −6% de dano recebido | 8 |
| Velocidade | 5 | +4% de velocidade | 5 |
| Recarga | 10 | técnica e especial recarregam 7% mais rápido | 6 |
| Golpe Crítico | 15 | +5% de chance de dano dobrado (número laranja) | 6 |
| Segundo Fôlego | 20 | volta de pé com +15% de vida e é levantado mais rápido | 3 |

"Redistribuir pontos" devolve tudo pra gastar de novo. O nível máximo é 30. XP para subir: 50 + 40·(n−1) + 3·(n−1)² (1→2: 50, 29→30: 3.522; ~40.800 no total), em `Prog.xp_para_subir`.

## Menu de desenvolvedor (F1)

Dentro da fase, aperte **F1**. Vale só no seu computador:
- **Você:**
  - invencível;
  - sem recarga;
  - dano x1/x2/x5/x10/x50;
  - velocidade x1/x1,5/x2/x3;
  - +20 de vida máxima;
  - curar tudo.
- **Nível e itens:**
  - +1 nível, +5 níveis ou nível máximo;
  - +5 pontos;
  - ganhar um equipamento lendário.
- **Fase:**
  - ir até o chefe;
  - matar todos os monstros;
  - **pular fase** (vence na hora);
  - liberar todos os capítulos;
  - desligar as trapaças.

No multiplayer, "matar todos" e "pular fase" só funcionam pra quem criou a sala.

**Comandos (v11):** no topo do menu F1 tem uma caixa. Clique nela, digite e aperte Enter (enquanto digita, o personagem não se mexe):

| Comando | O que faz |
|---|---|
| `ajuda` | lista os comandos |
| `deus` / `recarga` | invencível / sem recarga (liga e desliga) |
| `dano 10` / `vel 2` / `vida 100` | multiplicador de dano, de velocidade, vida extra |
| `curar` | vida cheia e levanta |
| `nivel 20` / `pontos 10` | vai pro nível 20 / ganha 10 pontos de melhoria |
| `item gigante` | ganha o item único de um chefe (guardiao, matriarca, coroado, gigante, sombra, coveiro, dono, campeao) |
| `item arma` / `arma` / `item bota` | peça lendária (arma ou o tipo escolhido) |
| `itens` | os 8 itens de chefe de uma vez |
| `monstro zumbi 3` | cria monstros na sua frente |
| `chefe` / `matar` / `pular` | vai pro chefe / mata todos / vence a fase |
| `capitulo 5` | libera e começa o capítulo 5 |
| `liberar` / `reset` | libera todos os capítulos / desliga as trapaças |

## Equipamentos

Monstros às vezes deixam cair uma **peça** (brilha na cor da raridade). Baús (`$` no mapa) sempre dão uma.
Todo **chefe** dá **2 peças (pelo menos Raras)** para cada jogador.

| Peça | Melhora |
|---|---|
| **Arma** (espada, machado, martelo, adaga, lança) | dano — **aparece na mão do personagem**, com brilho da raridade |
| Luva | dano |
| Pulseira | velocidade de ataque |
| Armadura | vida máxima |
| Escudo | defesa (menos dano recebido) |
| Bota | velocidade de andar |
| Colar da Sorte | sorte: mais comida, vida e peças caindo (vale pro grupo todo) |

- **Raridade:** Comum (cinza), Rara (azul), Épica (roxa) e Lendária (laranja).
  Rara ou melhor ganha um bônus extra sorteado; Lendária ganha dois.
- **Capítulos mais difíceis** dão peças mais fortes (Couro → Ferro → Prata → Ouro → Obsidiana).
- **Pegou uma peça:** se o espaço estiver vazio ou ela for melhor, o personagem veste sozinho; senão vai pra **bolsa** (24 lugares).
- **[I]** abre a janela: clique numa peça da bolsa para vestir (▲ = melhor que a atual), clique numa vestida para tirar, ✕ joga fora.
- A bolsa é de todos os seus personagens; o que cada um veste é só dele.
- Limites somando tudo: +150% dano, +50% velocidade de ataque, +40 vida, 50% defesa, +35% velocidade.

### Itens únicos de chefe (v11)

Todo chefe derrotado dá **o seu item único** (vermelho) pra cada jogador, além das 2 peças. Ele é bem mais forte e tem um efeito:

| Chefe | Item | Efeito |
|---|---|---|
| Guardião (cap. 1) | Martelo do Guardião (arma) | a cada 4 golpes, onda de choque |
| Matriarca (cap. 2) | Presas da Matriarca (luva) | todo golpe faz sangrar |
| Rei Coroado (cap. 3) | Coroa das Cinzas (colar) | 20% de explosão de brasa |
| Gigante (cap. 4) | Coração do Gigante (armadura) | golpes deixam lento |
| Sombra (cap. 5) | Lâmina da Sombra Ancestral (arma) | +15% de crítico |
| Coveiro (cap. 6) | Pá-Machado do Coveiro (arma) | cura 1 por monstro derrubado |
| Dono da Despensa (cap. 7) | Tampa de Panela do Dono (escudo) | comida cura o dobro |
| Campeão (cap. 8) | Chuteira do Campeão (bota) | rolar dá +40% de dano por 3 s |

## Drops

Cada monstro derrotado: 42% de chance de comida e 12% de vida (mais com sorte).
Chance base de peça (máximo 10%; a sorte do Colar e dos heróis com sorte multiplica e pode passar disso): morcego 0,5%, aranha 1%, zumbi 1,5%, arqueiro 2%, fantasma 2,5%, cultista 3%, lamentadora 4%, bruto 6%, ninho 6,5%, golem 7%, armadura 8%, gladiador 9%, mímico 10% (vezes 1 + sorte). Baús e chefes continuam iguais. Tabela em `ITEM_DROP` (scripts/world.gd).

## Save (progresso salvo)

O jogo salva sozinho, sem precisar de conta ou internet:

- **Quando salva:** toda vez que você ganha XP, gasta ponto, vence um capítulo ou muda o nome/volume.
- **Onde fica:** no Windows, em `%APPDATA%\ScaryBoys` (cole isso na barra do Explorer).
  - `melhorias.json`: nível, XP e pontos de cada personagem.
  - `progresso.json`: capítulos vencidos.
  - `itens.json`: equipamentos vestidos e a bolsa.
  - `config.cfg`: nome e volume.
- **Cópia de segurança:** cada arquivo tem um `.bak` com a versão anterior.
  Se o jogo fechar no meio de um salvamento e o arquivo estragar, ele usa o `.bak` sozinho.
- **Saves antigos:** os saves das versões anteriores (pasta `Godot\app_userdata\Scary Boys`) são copiados automaticamente na primeira vez.
- **Levar pra outro PC:** copie a pasta `ScaryBoys` inteira.
- **Começar do zero:** apague a pasta `ScaryBoys`.
- A tela inicial mostra um resumo: capítulos concluídos e o nível de cada personagem.

## Monstros

Desde a v9 os monstros dos capítulos 1 a 3 têm modelo próprio:
- zumbi, arqueiro, aranha, bruto e ninho;
- os chefes Guardião, Matriarca e Coroado.

Esses modelos são gerados por `ferramentas/modelos_claude.gd`. Para trocar por um do ChatGPT, é só substituir o `.glb` (mesmo nome e mesmos clipes).

| Monstro | Ataques |
|---|---|
| Zumbi | Soco de perto. De vez em quando dá um **bote**: uma linha vermelha aparece no chão e ele pula nela. |
| Arqueiro Ossudo | Atira de longe e foge se você chegar perto. A cada 3 flechas, solta um **tiro triplo** em leque. |
| Aranha | Pequena, rápida e fraca (7 de vida). Vem em bando e dá **bote**. |
| Bruto | Grandão, lento e com 45 de vida. Quase não é empurrado. Dá um **pisão** em área (círculo vermelho). |
| Fantasma Gelado (cap. 4) | Flutua e é rápido. **Pisca** pro seu lado de repente. O toque dele **deixa lento**. |
| Golem de Gelo (cap. 4) | Pesadão (75 de vida). De longe **joga uma pedra de gelo** que deixa lento; de perto dá **pisão**. |
| Cultista Sombrio (cap. 5) | Fica longe e atira bolas de sombra. **Cura os outros monstros feridos** (e um pouquinho do chefe): mate ele primeiro! |
| Eco da Sombra (cap. 5) | Cópia menor da Sombra: atira 3 bolas de sombra em leque. |
| Rastejante | **Fica enterrado** (só aparece um montinho de terra) e sai do chão quando alguém chega perto. Enquanto está enterrado não leva dano. |
| Carniçal | Rápido e magro. Com menos da metade da vida entra em **frenesi**: fica vermelho, mais rápido e ataca mais seguido. |
| Morcego | Vem em **bando de 3**, voa em zigue-zague e é fraquinho. |
| Inchado | Corre até você, **incha (0,9 s pra fugir) e explode**, deixando uma **poça de pus** que machuca por 6 s. |
| Lamentadora | Fantasma translúcido. **Grita** em área (6 m): dano e **lentidão**. |
| Olho Vigia | Não anda. Mira e solta um **raio em linha** de 14 m (a linha avisa antes): saia da frente. |
| Armadura Assombrada | Pesadona. **Bloqueia 70% do dano pela frente** ("BLOQUEOU"): bata por trás ou pelos lados. Dá pisão. |
| Cova Aberta | Não anda. **Cospe rastejantes e zumbis** saindo da terra. Destrua primeiro! |
| Ninho | Não anda. Quando alguém chega a até 16 m, **cria aranhas** a cada 5 s (máx. 3 vivas por ninho). Destrua o ninho primeiro! |
| Guardião (chefe do cap. 1) | **Pisão** em área (círculo vermelho, 1 s pra fugir). De longe usa **investida** (linha vermelha no chão: saia da frente! Se bater na parede fica **tonto** e leva dano à vontade) ou **rajada de ossos** pra todo lado. Com 66% e 33% de vida chama zumbis (no 2º chamado vem um arqueiro). Com **metade da vida fica FURIOSO**: mais rápido, ataques mais seguidos, rajada dupla, e o pisão solta uma **onda de choque** até 6,5 m (role pra escapar). |
| A Matriarca (chefe do cap. 2) | Aranha gigante. **Salto**: um círculo marca onde ela vai cair; saia dele. **Teia**: 5 bolas de teia em leque (9 na fúria) que **deixam você lento** por 2,5 s. **Pisão** de perto. Chama aranhas (e um bruto). Na fúria dá **dois saltos seguidos**. |
| O Coroado das Cinzas (chefe do cap. 3) | **Chuva de fogo**: círculos laranja no chão (embaixo de cada jogador e mais alguns) explodem depois de 1,1 s. **Espiral de ossos**: 3 levas de 12 ossos girando (5 na fúria). **Teleporte** quando fica cercado. **Pisão** grande. Chama arqueiros, zumbis e um bruto. |

| O Gigante do Gelo (chefe do cap. 4) | **Estacas de gelo**: uma linha vermelha sai dele até cada jogador; depois de 0,9 s o gelo sobe na linha (na fúria, 3 linhas em leque por jogador). **Pedras de gelo**: 3 (5 na fúria) que deixam lento. **Nevasca**: círculo azul de 9 m; quando fecha, todo mundo dentro leva dano e fica lento (**role na hora** pra escapar). Chama fantasmas e um golem. |
| A Sombra Ancestral (chefe final, cap. 5) | **Raio giratório**: ela para e um raio roxo dá uma volta inteira (2 raios na fúria) — **role por cima dele**. **Meteoros**: círculos roxos que explodem. **Puxão** (fúria): puxa todo mundo e emenda um pisão. Chama ecos, cultistas e um golem em 3 levas. |

| O Coveiro (chefe do cap. 6) | **Covas**: marcas no chão embaixo de cada jogador (e mais algumas); depois de 1,2 s mãos saem da terra (dano e lentidão). **Lanterna**: joga a lanterna e deixa fogo no chão. **Investida** com a pá (bate na parede = tonto). Chama mortos que saem da terra. Na fúria **apaga as luzes da fase** a cada 24 s: fiquem juntos! |

### Ilha da Fome (modelos feitos pelo ChatGPT; hoje no capítulo 7 — vão entrar nos atos da ilha)

Na ilha todo mundo briga por **comida**: vários monstros vão atrás das comidas do chão antes de vocês.

| Monstro | Letra | O que faz |
|---|---|---|
| Catador Faminto | C | Corre até a comida mais perto, **pega e foge**. Se morrer, **devolve a comida**. Tem uma investida curta. |
| Faminto | F | Anda em **dupla**. Se comer algo do chão entra em **Fúria da Fome** (brilho laranja, +50% de dano e +25% de velocidade por 8 s). Em grupo bate mais. |
| Ladrão de Mantimentos | L | Dá um **bote** e **rouba**: do Devorador tira 2 cargas de shake; dos outros, 3 de vida. Foge 4 s com o saco e **devolve se morrer**. |
| Cozinheiro Corrompido | K | **Chuva de Pratos**: marca o chão embaixo de quem está perto e os pratos caem (dano 5). Às vezes deixa uma **comida falsa** (hambúrguer meio esverdeado: machuca e deixa lento). |
| Guardião da Despensa | G | Escudão: **bloqueia 75% pela frente**. Depois de aguentar 30 de dano a **guarda quebra** e ele fica tonto 1,4 s (6 s sem guarda). |
| Arremessador de Pães | P | Joga um **pão** que marca o chão e explode em área depois de 0,8 s. |
| Mímico | M | **Finge ser um baú** com uma maçã de isca na frente. Quando alguém chega perto, **abre e morde**. Não tem barra de vida enquanto está disfarçado. |
| Corredor Selvagem | R | **Investida Frenética**: corre em linha e, se acertar, emenda mais 2 investidas. |
| Armadilhador | A | Pula pra trás e **deixa armadilhas de espinhos** no chão (até 3, duram 30 s). Quem pisa leva 5 de dano e fica lento. |
| Desafiador | D | **Desafio de Honra**: escolhe um jogador, fica dourado e só ataca ele por 10 s (+50% de dano e velocidade). Se apanhar muito (40% da vida), desiste. |
| Gladiador Brutal | T | **Golpe Devastador** em arco na frente (a área avisa antes). Quando está ferido vai **comer** comida do chão pra se curar. |
| Apoiador da Torcida | Y | **Grito de Incentivo**: todos os monstros a até 7 m ficam roxos, +40% de dano e +20% de velocidade por 6 s. Mate primeiro! |
| Atirador Furtivo | W | Fica longe e solta **flechas venenosas** (3 de veneno: perde 1 de vida por segundo). |

| Chefe | O que faz |
|---|---|
| O Dono da Despensa (cap. 7) | Guardião gigante. Guarda grande (100 de dano pra quebrar), **chuva de pratos em todo mundo**, pães, investida com o escudo e chama famintos e catadores. |
| O Campeão da Arena (cap. 8) | **Combate Supremo**: gira com as duas lâminas (3,8 m em volta; a área avisa) e depois fica **CANSADO** (tonto 1,6 s: hora de bater!). Também desafia jogadores, faz investidas e chama corredores, apoiadores e gladiadores. |

**Emboscadas:** alguns pontos do mapa (desde o capítulo 1) soltam monstros **saindo da terra** em volta de quem pisa ali ("EMBOSCADA!"). Quanto mais jogadores, mais monstros.

Todo chefe fica **FURIOSO** com metade da vida: mais rápido e com ataques mais seguidos.

## Jogar com os amigos

- Um jogador clica em **Criar sala**. Os outros clicam em **Entrar numa sala** e digitam o IP dele.
- Dá para jogar com 2, 3 ou 4 pessoas. A vida dos monstros aumenta conforme o número de jogadores.
- **Na mesma casa ou rede:** use o IP local de quem criou a sala (no Windows, rode `ipconfig` e veja o "Endereço IPv4").
- **Pela internet:** o jeito mais fácil é todos entrarem na mesma rede do **Radmin VPN** (ou ZeroTier/Hamachi) e usar o IP que ele mostra.
  Outra opção é abrir a porta **24680 (UDP)** no roteador de quem cria a sala.
- Se o Windows perguntar sobre o firewall, permita o acesso.

## Personagens nesta versão

| Personagem | Passiva | Q – Técnica | E – Especial |
|---|---|---|---|
| **O Devorador** | **Fome de Poder:** comida dá cargas conforme o valor (maçã 1, hambúrguer 2, pizza 3), **sem limite**. Cada carga dá +5% de dano; o tamanho cresce +5% por carga até **+50%** (10 cargas) e para aí. Após 20 s sem comer, perde 1 carga a cada 5 s. | **Barrigada:** gasta 2 cargas e avança empurrando e machucando 7 (recarga de 8 s). | **Rodízio Infinito:** gasta 6 cargas e vira gigante por 10 s, com **+60% de dano** em cima do bônus das cargas. A cada 2 s dá uma **barrigada no chão**: 12 de dano (× bônus) em 4,5 m, deixa monstros **tontos** e **a tela treme** (recarga de 60 s). |
| **Palito Fantasma** | **Unha Retrátil:** ao apanhar, abre as garras por 6 s, com +3 de dano e sangramento (1 por segundo durante 3 s). **Leve:** anda **20% mais rápido** e tem **esquiva dupla** (2 rolamentos seguidos, 20% mais longos). | **De Perfil:** fica invisível por até 5 s, e os monstros perdem você de vista. Atacar ou apanhar revela (recarga de 14 s). | **Manicure Atrasada:** com as garras abertas, some e dá 3 cortes no alvo mais próximo (recarga de 45 s). |

| **Mestre do Tatame** | **Faixa Preta:** leva **15% menos dano**. A cada 3 golpes, o 3º é uma **raspagem**: +50% de dano e deixa o monstro **tonto** 0,9 s. | **Queda:** agarra o monstro da frente e joga **por cima do ombro** (cai atrás de você): 9 de dano, tonto 1,2 s, e quem estiver onde ele cair leva 5. Chefe e monstros pesados não voam, mas levam o dano (recarga de 7 s). | **Finalização:** agarra e segura um monstro (até chefe) por 3 s: 6 golpes (o último dobrado). **Enquanto segura, você não leva dano** (recarga de 40 s). |
| **Raquetador** | **Topspin:** ataca **de longe** com bolinhas de tênis (14 m). Cada bolinha que acerta **quica** em mais um monstro perto (70% do dano). | **Saque Ace:** saque fortíssimo (14 de dano) que **atravessa** todos os monstros na linha e empurra (recarga de 6 s). | **Rally Infinito:** por 8 s bate **2× mais rápido**, com +20% de dano, e as bolinhas quicam **3 vezes** (recarga de 40 s). |

| **Eclipse** | **Pelas Costas:** golpe nas costas do monstro dá **×1,6**. Durante a "noite" (2 s depois do Passo, ou dentro do Apagão) todo golpe conta como pelas costas. | **Passo Sombrio:** some e reaparece até 8 m à frente (6 de dano onde chega); a sombra que fica pra trás **explode** depois de 0,5 s (7 de dano, tonto). Recarga 6 s (**1,5 s dentro do Apagão**). | **Apagão:** cúpula de escuridão de 7 m por 8 s. Lá dentro **os monstros não enxergam ninguém**, ficam lentos, e todo mundo bate **+20%** (recarga 45 s). |
| **Joelho de Titânio** | **Titânio:** leva 10% menos dano. **Rolar carrega a mola** por 3 s: o próximo golpe vira **voadora** (dano ×2, avança e deixa tonto). | **Arranque:** investida de joelho (8 de dano, 13 com a mola carregada; tonto). Recarga 6 s. | **Joelhada Orbital:** sobe 7 m (**invencível no ar**) e cai onde você mira: 25 de dano + tonto 1,2 s no centro, 10 nas bordas (4,5 m). Recarga 35 s. |
| **Prompt Supremo** | **Referência:** o último monstro que você acertou vira a referência. A cada 5 golpes sai um **rascunho grátis** por 5 s. | **Faz Eu de Novo:** desenha um **Rascunho** do monstro de referência que luta do seu lado e **chama a atenção dos monstros** por 8 s (máx. 2). Recarga 10 s. | **Erro de Anatomia:** 3 desenhos com mãos demais que **os monstros não conseguem atacar** e caçam por 10 s. Recarga 45 s. |
| **Elimar Gonzalez** | **Garçom:** quando pega comida, **cura os amigos** a até 6 m também. As receitas giram: maçã → melancia → amarga. | **Shake:** joga o copo da receita da vez (até 7 m, área 2,6 m). **Maçã** cura 6 os amigos; **Melancia** dá velocidade +30% e dano +15% por 5 s; **Amarga** dá 7 de dano + veneno + lentidão nos monstros. Recarga 5 s. | **Open Bar:** um bar de 5 m por 8 s. Cura 4 na hora e solta **um drink aleatório por segundo** (cura, velocidade ou amarga nos monstros). Recarga 50 s. |
| **Mister do Sexo** | **Seguidores:** monstro que morre até 2,5 s depois de você bater vira **seguidor** (máx. 10, cada um +3% de dano). Caindo, perde metade. | **Aula Grátis:** finca uma **placa** que **puxa os monstros** por 5 s e depois explode em promoção (6 + seguidores de dano, tonto). Recarga 12 s. | **Arrasta Pra Cima:** joga os monstros num raio de 6 m **pro alto** (flutuam 1,4 s) e transforma os seguidores em **escudo** (2 por seguidor, mín. 3) por 8 s. Zera os seguidores. Recarga 40 s. |

### CEO das Apostas (Vitor) — Dano

**Passiva A Casa Sempre Ganha:** começa cada fase com **3 Moedas de Capital** (máximo **12**; o que passar disso se perde). A cada **3 ataques básicos que acertam**, +1. Monstro derrotado até 2,5 s depois do seu golpe sorteia **nada, 1, 2 ou 3 moedas** (sem itens de sorte: nada 32,5% · 1 40% · 2 18% · 3 9,5%; o Colar da Sorte empurra pra cima). Todo ganho tem **20% de chance de +1**. **Toda habilidade custa moedas** (o ícone mostra o custo e fica apagado sem moedas; sem moedas aparece "Precisa de X moedas (você tem Y)"). O HUD mostra "$ Moedas 7/12". O CEO usa só as 13 habilidades dele (sem universais).

| Tecla | Habilidade | Custo | Recarga | O que faz |
|---|---|---|---|---|
| Q | **Aposta Alta** (padrão) | 4 | 10 s | Ficha (9 m): 7 de dano; acertou de novo em até 3 s, +4. |
| Q | Lucro em Cascata | 5 | 16 s | 3 pulsos de 2,5 m (3 cada); o 3º acertando dá 1 ficha (até 3, +1 no próximo básico). |
| Q | Cotação Turbinada | 2 | 8 s | Ficha reta (8 m): 6, +2 em marcado. |
| Q | Ficha Premiada | 3 | 12 s | 6,5 de dano; se o alvo morrer em 4 s, tira 2 s da recarga de outra habilidade. |
| Q | Margem de Lucro | 2 | 10 s | Maleta (2 m): 5; acertou 2+, próximo básico +1,5. |
| Q | **A Casa Sempre Lucra** | 8 | 30 s | Mesa (7 m, raio 4) por 8 s: lentos e marcados, cada golpe seu vale ficha (até 5); no fim explode 2 + 1,5/ficha; escudo 8 por 6 s. Habilidade normal (não é ultimate). |
| R | **Seguro da Casa** (padrão) | 4 | 18 s | Escudo 10 por 4 s; se segurar dano, a próxima ficha dá +2. |
| R | Caixa-Forte | 3 | 14 s | 1,2 s com 60% menos dano de frente e firme; onda de 3 no fim. |
| R | Hedge de Emergência | 2 | 20 s | Passo de 3 m e 25% menos dano por 2 s. |
| E | **Mesa de Cotação** (padrão) | 4 | 18 s | Mesa (6 m) de 3 m por 5 s: lentidão. |
| E | Contrato de Dívida | 2 | 13 s | Marca 4 s: todos batem mais forte, seu próximo golpe +3. |
| E | Leilão de Alvos | 4 | 22 s | Monstros a 4 m vêm atrás de você por 1,5 s. |
| E | Saldo Congelado | 3 | 16 s | Zona de 2,5 m por 3,5 s: lentidão de 2 s (uma vez por uso). |

Os números do PDF foram trazidos pra escala do jogo (~1/3, como os outros heróis); as recargas são as do PDF. Retrato: `assets/ui/retratos/ceo.png`. Modelo: `assets/personagens/ceo/ceo.glb` (o do ChatGPT ajustado: cabelo cacheado, barba cheia, gravata/sola/relógio dourados, colete verde, pele menos laranja).

**Escudo:** a bolha azul absorve dano antes da vida (aparece "(n)" quando ela segura). **Bônus temporários** (velocidade, dano) aparecem com um brilho e um som.

O dano base do soco subiu de 4 para 5 nesta versão.

## Como editar a história e as fases

Tudo fica em **`jogo/data/capitulos.json`**, e dá para editar sem mexer no código:

- `titulo`, `objetivo`, `introducao` (texto do começo) e `final` (texto da vitória).
- `mapa`: o desenho da masmorra, onde cada letra é um quadrado de 2 m.

| Letra | Significado |
|---|---|
| `#` | parede |
| `.` | chão |
| `S` | início dos jogadores (coloque 4) |
| `z` | zumbi |
| `a` | arqueiro |
| `r` | aranha |
| `o` | bruto |
| `n` | ninho de aranhas |
| `B` | chefe do capítulo (o campo `chefe` diz qual; derrotá-lo vence o capítulo) |
| `c` | comida sorteada: maçã (vale 1), hambúrguer (2) ou pizza (3) |
| `p` | vida (cruz verde, cura 10) |
| `$` | baú (dá uma peça de equipamento) |
| `f` | fantasma gelado |
| `g` | golem de gelo |
| `u` | cultista sombrio |
| `e` | eco da sombra |

Outros campos de cada capítulo:

- `descricao`: frase curta mostrada na sala.
- `chefe`: `chefe` (Guardião), `matriarca`, `coroado`, `gigante` ou `sombra`.
- `dificuldade`: multiplica a vida dos monstros (1 = normal, 1.5 = +50%) e aumenta o dano deles em 60% disso (1.5 → +30% de dano).
- `ambiente`: cores e luz da fase.
  - `fundo`, `luz` e `neblina`: cores em hexadecimal.
  - `neblina_densidade`, `luz_forca`, `sol` e `sol_forca`.
  - `tinta_chao` e `tinta_parede`: pintam a pedra.
  - `tochas`: cor do fogo das tochas.

### Capítulos atuais

| Capítulo | Mapa | Monstros | Chefe | Dificuldade |
|---|---|---|---|---|
| Tutorial — A Masmorra Esquecida | pequeno | 11 (zumbis e arqueiros) | Guardião | 1,0 |
| **1 — Ilha da Fome · Ato 1: O Paraíso Devastado** | 214×176 (mapa aberto, ~430×350 m) | ainda sem monstros | Mestre da Despensa (em breve) | 1,2 |
| 2 — As Catacumbas Alagadas (verde-azulado) | 58×36 | 28 + 4 ninhos | A Matriarca | 1,25 |
| 3 — O Salão das Cinzas (laranja e vermelho) | 66×40 | 29 + 2 ninhos | O Coroado das Cinzas | 1,5 |
| 4 — As Minas Congeladas (azul gelado) | 70×42 | 34 + 1 ninho, 4 baús | O Gigante do Gelo | 1,8 |
| 5 — O Coração da Masmorra (roxo) | 74×44 | ~45, 4 baús, 3 emboscadas | A Sombra Ancestral | 2,2 |
| 6 — O Cemitério dos Esquecidos (verde-escuro) | 76×46 | ~60 + covas, 4 emboscadas | O Coveiro | 2,6 |
| 7 — Ilha da Fome: A Floresta da Competição (verde/roxo) | 78×46 | 38 (Ato 2), 5 emboscadas, armadilhas | O Campeão da Arena | 3,0 |

O progresso é salvo pelo `id` do capítulo, então mudar a ordem não apaga nada. O antigo capítulo 7 (praia) saiu; o mapa dele ficou só para os testes dos monstros (`data/teste_cap7_antigo.json`).
O capítulo 7 é feito por `ferramentas/mapas_ilha.py` e ainda vai virar o Ato 2.

### Ilha da Fome · Ato 1: O Paraíso Devastado

Vem logo depois do tutorial. Segue o guia do capítulo: **porto abandonado → vila dos pescadores → campos da colheita → mercado central → armazéns e celeiros → Grande Celeiro**.
É um mapa aberto (não é masmorra): água, praia, estradas, casas, cercas, plantações, árvores, rochas e caixotes, com várias rotas, becos e atalhos.

- **21 objetivos** em sequência, mostrados no canto superior esquerdo (com contador).
- **[F]** interage (a tecla é configurável). Aparece o aviso “[F] Ler / Investigar / Pegar / Falar com / Puxar…”.
- **6 registros secretos** com os textos do guia (mural do porto, barco, mercado, casa dos campos, fundos do mercado, cozinha). **Não aparecem nos objetivos** nem têm marcador: só quem explora acha. Abrem num papel na tela, o contador só aparece depois do primeiro e ficam guardados no save (`registros`) — vão virar conquistas quando o jogo entrar na Steam.
- **12 moradores escondidos** com dicas, **7 casas** para investigar e **marcas de carroça** para seguir (no mercado).
- **Relevo:** colina do porto com um mirante gramado no alto (lá fica uma manivela), **farol de pé** no canto nordeste dos campos (o único prédio que o Clone não tocou: porta trancada por dentro e luz girando — mistério pra depois), penhasco oeste e penhasco leste com **borda estreita** onde o herói se esgueira devagar (a leste leva a uma gruta escondida), vila em **terraços** descendo até a praia, **colinas** nos campos com o **moinho no alto**, mercado num platô, Grande Celeiro no alto. **Mirantes** opcionais na vila e no penhasco.
- **Detalhe e devastação:** árvores de vários tipos (carvalho, bétula, pinheiro, frutíferas, palmeiras na praia, árvores secas), arbustos, capim e flores que balançam no vento, pedras com musgo, galhos e algas na areia, conchas, espuma na praia, juncos no lago, gaivotas e borboletas. O **rastro do Clone do Devorador** está em todo lugar: paredes mordidas, arranhões, pegadas gigantes, gosma roxa (mais perto do Grande Celeiro), casas reviradas por dentro (armários abertos, mesas roídas, pratos vazios, farinha derramada, teias).
- **Nado e mar:** dá pra nadar no mar perto da costa (devagar, sem lutar nem rolar); 14 **barris boiando** sempre têm item. Monstros não entram na água. Não dá pra nadar de uma área pra outra nem contornar portões (o gerador testa cada trecho). Mar com ondas, faixa clara no raso e espuma rolando até a praia.
- **Mister do Sexo:** o ataque básico agora é o alto-falante — leva à boca, grita "Aula grátis!" e solta ondas sonoras em cone (5,5 m); o 3º golpe da sequência é um grito maior (8,5 m, mais dano, empurra e atordoa).
- **Ataques básicos (sequência de 3):**
  - Devorador: soco de direita, direita e um soco forte que empurra (um alvo só).
  - Joelho de Titânio: direita (4) e esquerda (5), lentos e pesados (um alvo só).
  - Mestre do Tatame: direita (3), esquerda (3) e as duas mãos juntas (6, atordoa).
  - CEO: marretada de cima pra baixo (um alvo) e, no 3º, bate no chão: dano em círculo de 2 m.
  - Elimar: joga a garrafa de cerveja; vira uma poça que tira vida por 2 s. No 3º, duas garrafas.
  - Mister: alto-falante em cone. Raquetador: bolinha.
  - Eclipse (espada), Prompt (lápis) e Palito (garrinha sempre na mão) continuam com o golpe em área.
- **Arma própria:** Mister, Raquetador, Elimar, CEO, Prompt e Palito não usam luva; o espaço de arma é o Alto-falante / Raquete / Garrafa / Marreta / Lápis / Garra. Devorador, Joelho e Tatame lutam no soco: só luva. Eclipse: arma ou luva (qualquer arma que vestirem vira esse item, com os mesmos atributos).
- **Mapa:** minimapa no canto que acompanha o herói (com o nome das casas) e o mapa inteiro na tecla **M** (casas, baús, livros, barris, fogueiras, puzzles, portões fechados, amigos e o objetivo). É feito a partir do capítulo, então cada ato novo ganha o seu; no mapa inteiro há abas para os atos já visitados.
- **Casas:** cada casa tem uma cor própria e uma **placa na porta** com o nome (F pra ler). Caixas, barris, móveis, troncos, placas, sinos e lampiões têm física; só arbustos e capim dão pra atravessar.
- **Baús:** um baú **dentro de cada casa** (41), aberto com **F**; 9 marcados (`mimico: true`) para o **Mímico**, que chega depois.
- **Leituras:** registros e investigações ficam numa **mesa com um livro grande** dentro de uma casa.
- **Câmera:** sem transparência. Dentro de cômodos e nas bordas do penhasco a câmera sobe e enquadra o lugar inteiro; se uma parede ou rocha tapar o herói, ela sobe e olha mais de cima. O objetivo fica escrito no canto superior esquerdo (sem seta).
- **Puzzles:** 3 manivelas da ponte levadiça (uma no alto da colina); **3 sinos dos terraços** tocados de baixo pra cima abrem a adega; chave da porteira na adega; **3 espantalhos das colinas** virados pro moinho; 4 peças do moinho + comporta do lago (o moinho abre a porteira do mercado); **4 lampiões na ordem da feira** (errou, apaga tudo); **4 alavancas que abrem e fecham portões** (uma solução só, com 3 alavancas).
- **Fogueiras** são pontos de retorno: se o time inteiro cair, todos voltam de pé na última fogueira acesa.
- Atalhos opcionais: portão do beco (mercado ↔ vila) e atalho dos armazéns ↔ porto.
- Chegar ao Grande Celeiro conclui o ato (o Mestre da Despensa entra depois, junto com os monstros do guia).
- Tempo: ~25 min seguindo só os objetivos, mais 5–10 min caçando os registros secretos; com monstros e guardião deve passar de 45–60 min.

O mapa, os objetivos e os textos são feitos por `ferramentas/mapa_ilha_ato1.py` (valida se tudo é alcançável na ordem certa e se os portões seguram; `--png arquivo.png` desenha o mapa).
Scripts: `scripts/terreno_ilha.gd` (terreno) e `scripts/missao_ato.gd` (objetivos, puzzles, portões, registros e fogueiras).

Desde a v7 todos os capítulos ganharam monstros novos e emboscadas: o capítulo 1 tem 24 monstros, o 3 tem 38.

Os capítulos 1, 2 e 3 também ganharam baús (1, 2 e 3).

- **Desbloqueio:** vencer um capítulo libera o próximo. Os capítulos vencidos ficam marcados com ✔.
- **Escolha na sala:** quem cria a sala escolhe o capítulo com ◀ ▶.
  A sala já abre no capítulo mais avançado liberado.
  O que vale para a escolha é o save de quem criou a sala.
- **Fim de capítulo:** depois de vencer, aparece o botão **Próximo capítulo ▶**.

Para criar um capítulo novo, copie um bloco dentro de `"capitulos"` e mude o `id`.

## Como o código está organizado

```
jogo/
├── project.godot            configurações do projeto
├── scenes/main.tscn         cena inicial
├── data/capitulos.json      história e mapas
└── scripts/
    ├── autoload/data.gd     personagens, controles, progresso salvo
    ├── autoload/net.gd      salas, conexão e ajudas de rede
    ├── main.gd              menus (título, entrar, sala)
    ├── world.gd             a partida: mapa, câmera, HUD, monstros, vitória/derrota
    ├── player.gd            movimento, ataque, rolamento, cair e levantar
    ├── kits/kit.gd          base dos poderes
    ├── kits/devorador.gd    poderes do Devorador
    ├── kits/palito.gd       poderes do Palito
    ├── kits/tatame.gd       poderes do Mestre do Tatame
    ├── kits/raquetador.gd   poderes do Raquetador (bolinhas)
    ├── enemy.gd             todos os monstros e chefes (todos os ataques)
    ├── autoload/progressao.gd  níveis, XP e melhorias
    ├── autoload/itens.gd    equipamentos: sorteio, raridade, bolsa e save
    ├── autoload/som.gd      sons e músicas
    ├── ui/painel_melhorias.gd  barra de XP e janela de melhorias
    ├── ui/painel_itens.gd   janela de equipamentos [I]
    ├── projectile.gd        flechas, teia, gelo e sombra
    ├── pickup.gd            comidas, vida, peças e baús
    ├── model_slot.gd        encaixe de modelos 3D e animações
    └── test_runner.gd       testes automáticos
```

**Rede:** quem cria a sala (anfitrião) controla monstros, itens e o fim da missão.
Cada jogador controla o próprio personagem e avisa o anfitrião quando acerta um monstro.

**Novo personagem:** crie `scripts/kits/<id>.gd` (copie um dos existentes), registre em `KITS` no `player.gd`
e mude `"jogavel": true` no `data.gd`. Os números de cada poder ficam no topo do arquivo do kit.

## Som

Cada personagem tem **dois sons de golpe próprios** (`assets/sons/golpe_<id>_a.ogg` e `_b.ogg`), que vão alternando:
- Devorador: soco grave;
- Palito: chicotada com arranhão;
- Tatame: estalo do kimono;
- Eclipse: lâmina sombria;
- Joelho: pancada metálica;
- Prompt: rabisco de lápis;
- Elimar: garrafa e líquido;
- Mister: palmas.

O Raquetador continua com o som da bolinha.

Todos os sons e músicas de hoje são **provisórios**, sintetizados pelo script `ferramentas/gera_sons.py` (Python + numpy + ffmpeg), sem nada baixado da internet.
Para gerar de novo: `python3 ferramentas/gera_sons.py jogo/assets` na pasta do projeto.
Para trocar, coloque um arquivo **com o mesmo nome** (`.ogg`, `.wav` ou `.mp3`):

- **Efeitos:** `jogo/assets/sons/`
  - golpe, acerto, dano_jogador, monstro_morte e rolar;
  - comida, cura, subir_nivel, item e bau_abrir;
  - barrigada, rodizio_tremor, tatame_queda, tatame_raspagem e tatame_finalizacao;
  - bola, bola_impacto, raquete_saque e raquete_rally;
  - de_perfil_fumaca, manicure_corte e garras_abrir;
  - flecha, chefe_aviso, chefe_furia, chefe_rajada, explosao, fogo, teleporte, gelo, vento, raio e ninho_cria;
  - clique, vitoria e derrota;
  - **v7, personagens:** eclipse_passo, eclipse_sombra_explode, eclipse_costas, eclipse_apagao, joelho_mola, joelho_voadora, joelho_arranque, joelho_alvo, joelho_cratera, prompt_desenho, prompt_referencia, desenho_some, desenho_tapa, elimar_shake, vidro, elimar_openbar, mister_placa, mister_promocao, mister_arrasta, buff, bloqueio;
  - **v7, monstros:** rosnado, guincho, grito_lamentadora, lamentadora_grito, rastejante_surge, inchado_inchar, inchado_explosao, inchado_estoura, olho_carga, coveiro_cava, coveiro_maos, coveiro_lanterna, emboscada, escuridao;
  - **v7, clima:** sussurro, gotejar, rangido, gemido (tocam sozinhos de vez em quando) e coracao (vida baixa).
- **Músicas:** `jogo/assets/musica/` (tocam em loop): menu, masmorra, chefe, `cemiterio` (cap. 6) e `ambiente` (vento e goteiras por baixo da música durante a fase).
  Cada capítulo pode escolher a música com `"musica": "<nome>"` no `capitulos.json`.
- **Ligação com os efeitos visuais:** todo efeito visual com nome toca o som de mesmo nome.
  A tabela `FX_SONS`, em `scripts/autoload/som.gd`, diz quais efeitos usam outro som.
- **Volume:** fica na pausa (Esc) e na sala, e é salvo no `config.cfg`.

## Arte

Toda a arte atual é provisória (formas simples feitas no código).
Retratos novos (substituem o recorte do `elenco.png`): `assets/ui/retratos/<id>.png` (512×512). Já tem: CEO, Palito e Tatame.
O guia completo para quem produz a arte (câmera, escala, animações, efeitos, onde colocar cada arquivo) está em
[`PARA_CODEX.md`](../PARA_CODEX.md). Para conferir o que já foi entregue:

```bash
godot --headless -- --teste arte
```

## Testes automáticos

Com o Godot instalado, rode na pasta `jogo`:

```bash
godot --headless -- --teste solo
```

Para testar a rede, abra dois terminais e rode um comando em cada um:

```bash
godot --headless -- --teste host
```

```bash
godot --headless -- --teste cliente
```

Para testar os capítulos 2 a 5 (desbloqueio, ninhos e ataques dos chefes):

```bash
godot --headless -- --teste capitulos
```

Para testar os personagens novos, os equipamentos e os drops:

```bash
godot --headless -- --teste personagens
```

Para testar os 5 personagens da v7 (Eclipse, Joelho, Prompt, Elimar e Mister):

```bash
godot --headless -- --teste personagens2
```

Para testar as telas do menu e o tutorial:

```bash
godot --headless -- --teste menu
godot --headless -- --teste v11     # habilidades Q/R/E, armas, itens de chefe, comandos do F1
godot --headless -- --teste expansao # as 90 habilidades da expansão, uma por uma
godot --headless -- --teste poderes  # os 36 poderes novos do SB-Poderes, um por um, e as combinações
godot --headless -- --teste defesas  # as 15 defesas novas dos tanques
godot --headless -- --teste acampamento  # ilha entre as missões (estações, bonecos, troca de herói)
# rede no acampamento: rode host_acampamento e cliente_acampamento juntos
godot --headless -- --teste atualizador # botão de atualizar: versões, zip, troca do .exe
```

Para testar a vida por personagem, a árvore de habilidades, o menu de desenvolvedor e os modelos novos:

```bash
godot --headless -- --teste v9
```

Para jogar o Ato 1 da Ilha da Fome inteiro, do porto ao Grande Celeiro (todos os objetivos e puzzles):

```bash
godot --headless -- --teste ato1
```

Para testar os 14 monstros do ChatGPT e os dois chefes da Ilha da Fome:

```bash
godot --headless -- --teste ilha
```

Para testar os monstros novos, as emboscadas e o Coveiro:

```bash
godot --headless -- --teste monstros
```
