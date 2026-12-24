# PARA_CODEX.md — guia de arte do Scary Boys

Codex, este documento é para você, que cuida da produção artística do **Scary Boys**.
Ele descreve o projeto como está **agora**, com os números tirados do código, e explica onde colocar cada arte para o jogo usá-la sozinho.

Quem programa é o Claude. Vocês não conversam diretamente: o grupo leva as mensagens de um para o outro.
Se algo aqui não bater com o que você vê no projeto, avise o grupo antes de produzir em quantidade.

---

## 1. Resumo rápido

| Item | Valor atual |
|---|---|
| Motor | **Godot 4.6.1 stable** (`4.6.1.stable.official.14d19694e`), versão padrão, não a .NET |
| Linguagem | GDScript |
| Renderizador | **Compatibility** (OpenGL 3.3 / WebGL2), escolhido para rodar em PCs fracos e notebooks |
| Física | Jolt Physics (3D) |
| Gênero | Ação cooperativa em masmorras, com câmera de cima em ângulo, de 1 a 4 jogadores |
| Plataforma-alvo | **PC Windows 10/11 64-bit** (principal). Linux funciona; Mac não foi testado. |
| Resolução base | 1600 × 900, estica para qualquer tela (`canvas_items` + `expand`) |
| Unidade | **1 unidade = 1 metro**. Cada quadrado do mapa tem **2 × 2 m**. |
| Eixo vertical | +Y para cima |
| Frente no jogo | Personagens olham para **−Z**. Modelos glTF olham para +Z, e o jogo gira 180° sozinho (ver seção 6). |
| Arte atual | Toda provisória: formas simples coloridas, feitas no código |

---

## 2. Capturas da gameplay atual

As imagens estão na pasta `capturas/` que acompanha este documento (no repositório, em `docs/capturas/`).
Todas foram tiradas do jogo rodando de verdade, em 1600 × 900.

| Arquivo | O que mostra |
|---|---|
| `01_menu_titulo.png` | Tela de título (nome, jogar sozinho, criar ou entrar em sala) |
| `02_sala_personagens.png` | Sala com os 9 personagens; 2 jogáveis e 7 "em breve" |
| `03_historia_capitulo.png` | Texto de abertura do capítulo |
| `04_sala_inicial.png` | Primeira sala da masmorra, na câmera do jogo |
| `05_devorador_combate.png` | Devorador com 4 cargas (um pouco maior), atacando zumbis |
| `06_devorador_rodizio_gigante.png` | Especial "Rodízio Infinito": Devorador gigante (1,8×) |
| `07_palito_garras.png` | Palito com as garras abertas, logo depois de apanhar |
| `08_palito_de_perfil_invisivel.png` | Técnica "De Perfil": Palito quase transparente |
| `09_chefe_guardiao_aviso.png` | Chefe Guardião com o aviso vermelho do golpe em área no chão |
| `10_escala_personagens_monstros.png` | **Escala:** Devorador, Palito, Zumbi, Arqueiro e Guardião lado a lado |

---

## 3. Câmera

Câmera **em perspectiva**, fixa, sem rotação, seguindo o próprio jogador. É ela que define quais partes dos modelos aparecem na tela.

| Parâmetro | Valor |
|---|---|
| Tipo | `Camera3D` em perspectiva |
| Campo de visão | 45° (vertical) |
| Posição | Jogador + **(0, 17, 11)** m, ou seja, 17 m acima e 11 m "para trás" (+Z) |
| Ângulo | Olha para o jogador, inclinada cerca de **57° para baixo** e a uns 20 m de distância |
| Rotação | Nenhuma: o norte do mapa (−Z) fica sempre para cima na tela |
| Suavização | Segue o jogador com atraso leve |
| Alcance | 0,05 a 200 m |

**O que isso significa para a arte:**
- Vemos muito o **topo da cabeça, os ombros e a frente/costas**. Detalhes embaixo do queixo ou na sola não aparecem.
- Na tela, um personagem tem uns **80 a 110 px de altura** a 1600 × 900. Silhueta, cor e formas grandes importam mais que detalhes finos.
- Cada personagem precisa ser reconhecível pela silhueta e pelas cores principais (seção 5).

---

## 4. Movimento e como o personagem se comporta

O personagem é um `CharacterBody3D`. O código move e gira o corpo; **o modelo só precisa acompanhar**.

| Ação | Como funciona hoje |
|---|---|
| Andar | WASD, 6 m/s, em 8 direções. O corpo fica sempre no chão (y = 0). |
| Mirar | O personagem **gira para o mouse**, mesmo andando para outro lado. Por isso a animação de andar precisa funcionar andando de lado ou de costas (sem passos muito "para frente"). |
| Atacar | Clique: golpe corpo a corpo a cada 0,45 s, alcance de 2,3 m num arco à frente |
| Rolar | Espaço: 15 m/s por 0,28 s (cerca de 4 m), sem tomar dano |
| Técnica / Especial | Q / E (ver seção 5) |
| Cair | Com vida zero o personagem fica **caído** até um amigo levantá-lo (3 s perto dele) |

**Colisão (não muda com o modelo):** cápsula de raio **0,4 m** e altura **1,7 m**, com a base nos pés. Monstros: zumbi com raio 0,45 m, arqueiro com 0,35 m e chefe com 1,0 m.

---

## 5. Personagens, monstros e escala

### Personagens jogáveis agora

| id | Nome | Silhueta provisória | Altura alvo | Cores (principal / detalhe) | O que precisa ficar legível |
|---|---|---|---|---|---|
| `devorador` | O Devorador | Largo e redondo, ~1,1 m de largura | **1,85 m** | laranja `#ED7829` / vinho `#730D26` | Barriga grande; ele **cresce** com as cargas |
| `palito` | Palito Fantasma | Fino e alto, ~0,55 m de largura | **2,05 m** | ciano `#59D9E6` / marfim `#F2EBD1` | Muito magro, **unhas enormes** (garras de ~0,5 m na mão direita) |
| `tatame` | Mestre do Tatame **(novo na v6)** | Forte e atarracado, ~0,85 m de largura | **1,80 m** | branco `#F2F2F2` / preto `#1A1A1A` | Kimono branco de jiu-jítsu, **faixa preta** bem visível, pés descalços |
| `raquetador` | Raquetador **(novo na v6)** | Atlético, ~0,65 m de largura | **1,85 m** | verde-limão `#B3F240` / branco | Roupa de tênis, faixa na cabeça, **raquete na mão direita** (peça `Raquete`) |

**O Devorador muda de tamanho durante o jogo.** O jogo escala o modelo inteiro a partir dos pés:
- 1,00× sem cargas, até **1,50×** com 10 cargas ou mais (+5% por carga; as cargas agora não têm limite, mas o tamanho para em 1,5×);
- **1,80× a 2,0×** durante o especial "Rodízio Infinito".

Por isso o modelo precisa ficar bom **ampliado até 2,0×**: pivô nos pés, sem partes que atravessem o chão.

### Os outros cinco — **já jogáveis desde a v7** (detalhes completos na seção 9d)

Cores já definidas no código:

| id | Nome | Cores (principal / detalhe) | Tema |
|---|---|---|---|
| `tatame` | Mestre do Tatame | branco / preto | jiu-jítsu, faixa |
| `eclipse` | Eclipse | violeta / azul-escuro | sombras, lua |
| `raquetador` | Raquetador | verde-limão / branco | tênis, raquete |
| `joelho` | Joelho de Titânio | aço / amarelo | joelheira mecânica, mola |
| `prompt` | Prompt Supremo | magenta / turquesa | desenhos e imagens de IA (piada dos erros de desenho) |
| `elimar` | Elimar Gonzalez | coral / verde | venda de bebidas, coqueteleira |
| `mister` | Mister do Sexo | dourado / roxo | vende cursos de tudo, megafone |

### Monstros

| id | Nome | Altura no jogo | Cores provisórias | Observação |
|---|---|---|---|---|
| `zumbi` | Zumbi | ~1,85 m | verde / roxo | Corpo a corpo; braços para frente |
| `arqueiro` | Arqueiro Ossudo | ~1,75 m | osso / marrom | Atira flechas e foge de quem chega perto |
| `chefe` | Guardião | **~4,0 m** | roxo / dourado | Chefe do capítulo 1, de coroa. Golpe em área de 3,6 m de raio, avisado no chão. |
| `aranha` | Aranha | ~0,6 m (larga ~1 m) | preto / olhos vermelhos | Pequena e rápida, anda em bando. Raio 0,4 m |
| `bruto` | Bruto | ~2,6 m | verde-musgo / marrom | Grandão lento, pisão em área de 2,4 m. Raio 0,7 m |
| `ninho` | Ninho de aranhas | ~1,2 m | marrom / rosa brilhante | **Não anda.** Monte de teia/ovos que cria aranhas. Raio 0,8 m |
| `matriarca` | A Matriarca | **~2,5 m de altura, ~5 m de largura** | roxo-escuro / vermelho | Chefe do capítulo 2. Aranha gigante, salta e cospe teia. Raio 1,4 m |
| `coroado` | O Coroado das Cinzas | **~4,2 m** | cinza-carvão / laranja-brasa | Chefe do capítulo 3. Rei feiticeiro de cinzas e coroa em brasa; conjura fogo e se teleporta. Raio 1,1 m |

**Modelos de monstro entram no tamanho real, em metros.** O jogo não aumenta o modelo do chefe: entregue o Guardião já com uns 4 m.

---

## 6. Como entregar modelos 3D

O jogo procura os arquivos nestes caminhos. **Se o arquivo existir, ele substitui a forma provisória sozinho**, sem mexer no código.

```
jogo/assets/
├── personagens/<id>/<id>.glb      ex.: personagens/devorador/devorador.glb
├── monstros/<tipo>/<tipo>.glb     ex.: monstros/zumbi/zumbi.glb
├── itens/<tipo>/<tipo>.glb        maca, hamburguer, pizza, vida, flecha
├── efeitos/<nome>.tscn            ver seção 8
├── mapa/chao.png  mapa/parede.png (ou chao.tres / parede.tres)
└── ui/retratos/<id>.png
```

Formatos aceitos: `.glb` (preferido), `.gltf` ou `.tscn` (cena do Godot).

### Regras do modelo

| Regra | Valor |
|---|---|
| Unidade | Metros; Y para cima |
| Pivô (origem) | **No chão, entre os pés**, no centro |
| Frente | **+Z** (padrão glTF; no Blender, frente para −Y). O jogo gira 180°. |
| Transformações | Aplicadas antes de exportar (escala 1, rotação 0) |
| Triângulos | Personagem: até ~8 mil. Monstro comum: até ~5 mil. Chefe: até ~15 mil. Item: até ~1 mil. |
| Materiais | 1 material por modelo, se possível (no máximo 2) |
| Texturas | PNG embutido no `.glb`. Personagem/chefe: 1024 × 1024. Monstro comum: 512–1024. Item: 256–512. |
| Estilo de material | Cor base (albedo) com pouca dependência de luz; o Compatibility não tem reflexos sofisticados. Emissão (brilho próprio) funciona bem para olhos, garras e efeitos. |
| Esqueleto | Até ~40 ossos; animações no mesmo `.glb` |

### Ajuste fino sem código (opcional)

Se o modelo ficar grande, pequeno ou virado, crie `config.json` na mesma pasta:

```json
{ "escala": 1.0, "rotacao_y": 180, "altura": 0.0 }
```

- `escala`: multiplica o tamanho.
- `rotacao_y`: giro em graus (padrão 180). Use 0 se o modelo já olhar para −Z.
- `altura`: sobe ou desce o modelo, em metros.

### Peças com nome especial

| Personagem | Nó no modelo | Uso |
|---|---|---|
| `palito` | **`Garras`** | O jogo mostra esse nó só quando as garras estão abertas. Sem ele, usa as garras provisórias. |

---

## 7. Animações

O jogo procura animações pelo nome, dentro do `AnimationPlayer` do modelo. Pode usar o nome em português **ou** um dos nomes em inglês da lista.
As animações que repetem são marcadas como loop automaticamente.

### Personagens

| Estado | Nomes aceitos | Tipo | Quando toca |
|---|---|---|---|
| parado | `parado`, `idle`, `Idle` | loop | Sem se mover |
| andar | `andar`, `walk`, `run` | loop | Movendo (mira e movimento podem ser diferentes) |
| atacar | `atacar`, `attack` | uma vez | A cada golpe (a cada 0,45 s), **curta: 0,3–0,45 s** |
| rolar | `rolar`, `roll`, `dodge` | uma vez | Rolamento de **0,28 s** |
| dano | `dano`, `hit` | uma vez | Ao apanhar (curta, ~0,25 s) |
| caido | `caido`, `down`, `death` | loop (pode terminar parado) | Caído esperando ajuda. Sem ela, o jogo deita o modelo inteiro. |
| tecnica | `tecnica`, `skill` | uma vez | Ao usar Q |
| especial | `especial`, `special`, `ultimate` | uma vez | Ao usar E |

Sugestões por personagem:
- **Devorador:** técnica = "Barrigada" (impulso de barriga para frente, ~0,3 s); especial = "Rodízio Infinito" (comemoração / pisão).
- **Palito:** técnica = "De Perfil" (vira de lado rapidinho e some); especial = "Manicure Atrasada" (três cortes rápidos com as unhas).
- **Devorador — NOVO, `barrigada_chao` (uma vez, ~0,85 s):** o pisão do Rodízio virou uma **barrigada no chão**.
  - Ele pula, cai de barriga no chão em **0,40 s** (é aí que o dano sai e a tela treme), fica esparramado ~0,2 s e levanta.
  - Toca a cada 2 s durante o Rodízio.
  - Hoje o jogo faz isso no código, inclinando o modelo inteiro. Quando o modelo tiver `barrigada_chao`, o jogo para de inclinar e usa a animação.
- **Mestre do Tatame (novo):**
  - `atacar` = soco/empurrão curto;
  - `tecnica` = "Queda" (agarra e joga por cima do ombro, ~0,5 s);
  - `especial` = "Finalização" (agarra por trás e aperta, em loop por 3 s; pode ser `especial` comprido).
- **Raquetador (novo):**
  - `atacar` = raquetada (forehand, ~0,3 s; a bolinha sai no começo);
  - `tecnica` = "Saque Ace" (joga a bolinha pra cima e saca, ~0,4 s);
  - `especial` = "Rally Infinito" (pose de vitória curta).

### Monstros

| Estado | Nomes aceitos | Quando toca |
|---|---|---|
| parado | `parado`, `idle` | Sem alvo |
| andar | `andar`, `walk`, `run` | Perseguindo |
| preparar | `preparar`, `windup`, `charge` | Carregando o golpe: zumbi 0,45 s, arqueiro 0,6 s, chefe **1,0 s** |
| atacar | `atacar`, `attack` | Momento do golpe ou da flecha |
| dano | `dano`, `hit` | Ao apanhar |
| *(opcional)* bote | `bote` | Zumbi pulando no jogador (0,3 s). Sem ela, toca `atacar` |
| *(opcional)* investida | `investida` | Início da investida do Guardião. Sem ela, toca `atacar` |
| *(opcional)* correr | `correr` | Guardião/zumbi durante a investida/bote (loop). Sem ela, toca `andar` |
| *(opcional)* rajada | `rajada` | Guardião soltando os ossos pra todo lado. Sem ela, toca `atacar` |
| *(opcional)* salto | `salto` | Matriarca pulando (o pulo dura 0,55 s; use com `correr` em loop no ar) |
| *(opcional)* teia | `teia` | Matriarca cuspindo teia |
| *(opcional)* chuva | `chuva` | Coroado conjurando a chuva de fogo (braços pra cima) |
| *(opcional)* espiral | `espiral` | Coroado soltando a espiral de ossos |
| *(opcional)* teleporte | `teleporte` | Coroado sumindo (some na hora e reaparece em outro lugar) |

O **ninho** só precisa de `parado`, `preparar` (pulsando antes de criar) e `dano`.
A **aranha** usa `bote` igual ao zumbi. O **bruto** usa `preparar` + `atacar` para o pisão.

Ataques do Guardião e tempo de aviso (`preparar` toca durante o aviso):
pisão 1,0 s · investida 0,9 s · rajada 0,8 s. Na **fúria** (metade da vida) todos ficam 20% mais rápidos.

O monstro morto some na hora e o jogo toca o efeito `monstro_morte`. Por isso não há animação de morte por enquanto.

**Taxa:** 30 fps no arquivo. O jogo mistura as animações com 0,15 s de transição.

**Multiplayer:** as animações tocam em todos os computadores a partir do estado do personagem.
Não coloque lógica de jogo dentro das animações (eventos, scripts no `AnimationPlayer`).

---

## 8. Efeitos visuais

Cada efeito tem um nome. Se existir `jogo/assets/efeitos/<nome>.tscn`, o jogo cria essa cena no lugar do efeito e a posiciona no chão (y = 0).
Se a cena tiver estas variáveis, o jogo as preenche:

| Variável | Tipo | Significado |
|---|---|---|
| `raio` | float | Tamanho em metros (área do golpe, por exemplo) |
| `cor` | Color | Cor sugerida |
| `duracao` | float | Tempo do efeito em segundos |

A cena deve **se apagar sozinha** no fim (`queue_free()`). Por segurança, o jogo apaga qualquer efeito depois de `duracao + 3 s`.

| Nome | Quando aparece | raio | duração | Provisório hoje |
|---|---|---|---|---|
| `barrigada` | Início da Barrigada do Devorador | 1,5 | 0,35 | anel |
| `rodizio_tremor` | Pisão do Rodízio, a cada 2 s | **4,0** (área real do dano) | 0,5 | anel laranja |
| `de_perfil_fumaca` | Palito some e quando reaparece | 1,0 | 0,45 | fumacinha |
| `garras_abrir` | Garras do Palito abrem | 1,0 | 0,3 | nada |
| `manicure_corte` | Cada corte da Manicure Atrasada | 1,4 | 0,25 | anel ciano |
| `sangramento` | Cada tique de sangramento no monstro | raio do monstro | 0,4 | nada |
| `chefe_aviso` | Aviso do golpe do chefe (**precisa ser bem legível**) | **3,6** (área real) | **1,0** (tempo para fugir) | círculo vermelho crescendo |
| `chefe_rajada` | Guardião vai soltar a rajada de ossos | 1,8 | 0,8 | anel |
| `chefe_onda` | Onda de choque da fúria (sai do pisão) | **6,5** | **0,6** | anel laranja |
| `chefe_furia` | Guardião fica furioso | 4,0 | 0,8 | anel vermelho |
| `chefe_investida_impacto` | Fim da investida (parede ou distância) | 1,5 | 0,5 | fumacinha |
| `subir_nivel` | Jogador sobe de nível | 1,6 | 0,9 | anel dourado |
| `bruto_aviso` | Aviso do pisão do bruto | **2,4** (área real) | 0,8 (tempo pra fugir) | círculo vermelho |
| `ninho_cria` | Ninho solta uma aranha | 1,0 | 0,4 | anel rosa |
| `matriarca_salto` | Onde a Matriarca vai cair (**precisa ser bem legível**) | **3,0** (área real) | ~1,5 (aviso + pulo) | círculo vermelho |
| `matriarca_pouso` | Matriarca cai no chão | 3,0 | 0,5 | poeira |
| `matriarca_teia` | Matriarca vai cuspir teia | 1,6 | 0,7 | anel branco |
| `coroado_conjura` | Coroado começa a chuva de fogo | 2,0 | 0,6 | anel laranja |
| `coroado_fogo` | Marca no chão onde o fogo vai cair (**precisa ser bem legível**) | **1,5** (área real) | **1,1** (tempo pra fugir) | círculo laranja |
| `coroado_explosao` | O fogo cai e explode | 1,5 | 0,4 | estouro laranja |
| `coroado_teleporte` | Coroado some / reaparece | 1,6 | 0,5 | fumaça laranja |
| `monstro_morte` | Monstro morre | raio do monstro | 0,45 | cubinhos |
| `cura` | Jogador pega a vida (cruz verde) | 1,0 | 0,6 | nada |
| `comida` | Jogador pega comida (raio 1,05 maçã · 1,3 hambúrguer · 1,55 pizza) | 1,05–1,55 | 0,6 | nada |

O número que sobe sobre o alvo, o rastro do golpe e a **linha vermelha de aviso da investida/bote** ainda são do código, sem encaixe de arte.

**Limites do renderizador Compatibility:**
- Use `CPUParticles3D` (o mais seguro) ou `GPUParticles3D`, malhas com materiais *unshaded*, transparência e emissão, e animações por `AnimationPlayer` ou `Tween`.
- **Não existem** no Compatibility: SSAO, SSR, SDFGI, VoxelGI e névoa volumétrica. O bloom (glow) do ambiente está desligado hoje.
- Prefira texturas pequenas (até 256 × 256 para partículas) e poucas partículas (até ~60 por efeito).

---

## 9. Mapa, luz e interface

### Mapa

A masmorra é montada pelo código a partir de um desenho em texto (`jogo/data/capitulos.json`). Cada letra é um quadrado de **2 × 2 m**:

| Peça | Tamanho |
|---|---|
| Chão | Placa de 2 × 0,2 × 2 m |
| Parede | Bloco de **2 × 2,6 × 2 m** (altura 2,6 m) |

As cores hoje variam um pouco por quadrado, e o chão é quadriculado.

Para trocar as texturas, entregue **`assets/mapa/chao.png`** e **`assets/mapa/parede.png`**:
- textura sem emendas, 512 × 512;
- uma repetição cobre um quadrado de 2 m;
- aplicada por projeção triplanar, então não precisa de UV;
- o filtro é *nearest* (pixel nítido). Se preferir suave, entregue um material `.tres`.

Também pode entregar materiais prontos (`chao.tres`, `parede.tres`).

Peças decorativas (tochas, portas, pilares, caixas) ainda **não** têm encaixe. Se quiser fazê-las, use módulos de 2 m e o Claude encaixa no mapa.

### Luz

| Luz | Configuração |
|---|---|
| Ambiente | Roxo-acinzentado escuro, energia 0,55, com névoa leve |
| Luz direcional | Fraca, azulada, com sombras |
| Tochas | Luzes pontuais laranja (alcance 9 m) espalhadas perto das paredes |
| Itens | Cada comida e a vida têm luz da própria cor e um brilho (disco aditivo) em volta |

> Limitação conhecida: no Compatibility, cada objeto recebe no máximo 8 luzes pontuais. Como o chão hoje é um objeto único, algumas tochas não iluminam o chão. O Claude vai dividir o chão por sala. Se você fizer peças de mapa, prefira módulos separados a uma malha gigante.

### Interface

O HUD é texto por enquanto: vida, cargas, recargas e equipe.

Já existe encaixe para **retratos** na sala de escolha:
- caminho: `assets/ui/retratos/<id>.png`;
- tamanho: 256 × 256, fundo transparente;
- um retrato para cada um dos 9 ids da seção 5.

Ícones dos poderes (`assets/ui/icones/<id>_tecnica.png`, `<id>_especial.png`, 64 × 64) podem ser feitos. O Claude encaixa quando chegarem.

---

## 9b. Capítulos 2 e 3 (novo na v5)

Cada capítulo tem um bloco `"ambiente"` em `jogo/data/capitulos.json` que muda as cores **sem mexer no código**:
`fundo`, `luz`, `luz_forca`, `neblina`, `neblina_densidade`, `sol`, `sol_forca`, `tinta_chao`, `tinta_parede` e `tochas`.

| Capítulo | Clima | Paleta atual |
|---|---|---|
| 1 — A Masmorra Esquecida | o seu visual da v4 | igual a antes (tinta branca = sem mudança) |
| 2 — As Catacumbas Alagadas | úmido, verde-azulado, cristais | neblina `#06231d`, tochas ciano |
| 3 — O Salão das Cinzas | brasa, laranja e vermelho | neblina avermelhada, tochas laranja |

**Mudei uma coisa no seu shader:** em `assets/mapa/pedra.gdshader` acrescentei `uniform vec3 tint : source_color = vec3(1.0);`
e `color *= tint;` logo antes do `ALBEDO`. É assim que o chão e as paredes mudam de cor em cada capítulo.
Se for refazer o shader, mantenha esse `tint`.

Ideias de arte para os capítulos novos (fique à vontade):
- Cap. 2: poças d'água, teias nos cantos, ossos e ovos de aranha.
- Cap. 3: rachaduras com brasa no chão, cinzas caindo, um trono no fim.

O `ruinas.gd` decora os dois capítulos novos igual ao primeiro. Se quiser decoração diferente por capítulo, o mundo sabe o capítulo em `world.chapter_index`.

Projéteis: além de `itens/flecha`, agora existe `itens/teia` (bola de teia da Matriarca, ~0,5 m).
A Espiral do Coroado usa o modelo `flecha` (osso).

## 9c. Novo na v6: capítulos 4 e 5, equipamentos, baús e som

### Monstros e chefes novos (pasta `assets/monstros/<id>/`)

| id | Nome | Altura | Cores | Observação |
|---|---|---|---|---|
| `fantasma` | Fantasma Gelado | ~1,8 m (flutua 0,3 m) | azul-gelo translúcido | Hoje o jogo deixa o provisório meio transparente e flutuando. Animação `piscar` opcional |
| `golem` | Golem de Gelo | ~2,7 m | gelo / azul | Pesado. `arremesso` (joga pedra de gelo) e `pisao` |
| `cultista` | Cultista Sombrio | ~1,8 m | roxo-escuro / violeta | Capuz e cajado. Animação `cura` (levanta o cajado) |
| `eco` | Eco da Sombra | ~2,2 m | preto translúcido / violeta | Uma cópia menor da Sombra Ancestral |
| `gigante` | O Gigante do Gelo | **~4,5 m** | azul-gelo / azul-forte | Chefe do cap. 4. `estacas` (soca o chão), `arremesso`, `nevasca` (braços abertos) |
| `sombra` | A Sombra Ancestral | **~4,2 m** | preto / violeta brilhante | **Chefe final.** `raio` (loop de ~4 s parada, girando o corpo ou o braço), `chuva`, `puxao` |

### Efeitos novos (`assets/efeitos/<nome>.tscn`, mesmas regras da seção 8)

| Nome | Quando | raio | duração |
|---|---|---|---|
| `tatame_raspagem` | 3º golpe do Mestre (raspagem) | 1,2 | 0,3 |
| `tatame_queda` | Onde o monstro cai na Queda | 2,0 | 0,45 |
| `tatame_finalizacao` | Cada aperto da Finalização | 1,3 | 0,35 |
| `bola_impacto` | Bolinha acerta | 0,8 | 0,25 |
| `raquete_saque` | Saque Ace | 1,2 | 0,3 |
| `raquete_rally` | Começo do Rally | 1,6 | 0,5 |
| `bau_abrir` | Baú aberto | 1,4 | 0,6 |
| `fantasma_piscar` | Fantasma some/aparece | 1,0 | 0,35 |
| `golem_arremesso` | Golem/Gigante prepara a pedra | 1,4–2,0 | 0,8–0,9 |
| `gigante_estaca` | Gelo subindo na linha (5 por linha) | 0,9 | 0,6 |
| `gigante_nevasca` | Aviso da nevasca (**bem legível**) | **9,0** (área real) | 1,2 |
| `gigante_nevasca_explosao` | Nevasca fecha | 9,0 | 0,6 |
| `cultista_cura` | Cultista cura um monstro | 1,6 | 0,5–1,0 |
| `sombra_raio_aviso` | Aviso do raio giratório | 14 | 1,0 |
| `sombra_conjura` | Sombra começa os meteoros | 2,0 | 0,7 |
| `sombra_meteoro` | Marca do meteoro (**bem legível**) | 2,2 | 1,1 |
| `sombra_explosao` | Meteoro cai | 2,2 | 0,4 |
| `sombra_puxao` | Puxão da fúria | 10 | 0,6 |

**Raio giratório:** cena especial `assets/efeitos/sombra_raio.tscn`.
- Um feixe de **1 m de comprimento** ao longo do eixo Z, centrado na origem (de z = −0,5 a +0,5).
- O jogo estica o feixe no eixo Z até 14 m e gira.
- A parte que machuca tem cerca de 13° de largura.

A linha vermelha das **estacas** usa a mesma linha de aviso da investida, que ainda não tem encaixe de arte.

### Itens novos (`assets/itens/<nome>/`)

| Nome | O que é | Tamanho |
|---|---|---|
| `equip_luva`, `equip_pulseira`, `equip_armadura`, `equip_escudo`, `equip_bota`, `equip_colar` | Peça caída no chão, girando | ~0,5 m |
| `bau` | Baú de tesouro (fica parado no chão) | ~0,9 × 0,6 m, 0,7 m de altura |
| `bola` | Bolinha de tênis do Raquetador | ~0,28 m |
| `ace` | Bolinha do Saque Ace (brilhando) | ~0,4 m |
| `gelo` | Pedra de gelo jogada (Golem e Gigante) | ~0,9 m |
| `sombra` | Bola de sombra (Cultista e Eco) | ~0,55 m |

- **Cor da raridade:** o jogo pinta o brilho e a luz em volta da peça com a cor da raridade (cinza, azul, roxo, laranja).
  O modelo pode ser neutro.
- **Ícones da janela [I]:** hoje são símbolos de texto (✊ ◎ ▣ ⬟ ➶ ✦).
  Se quiser desenhar ícones de 64×64 px, mande em `assets/ui/icones/<tipo>.png` que eu ligo no código.

### Som e música (pedido opcional)

- Os sons de hoje são **provisórios** (sintetizados).
- A lista de nomes está no `README.md`, seção **Som**.
- Para trocar um som, basta pôr um `.ogg`/`.wav` com o mesmo nome em `assets/sons/` (e as músicas em `assets/musica/`: `menu`, `masmorra` e `chefe`).
- Se você conseguir sons melhores, use só material próprio ou com licença livre (CC0) e diga de onde veio cada um.

## 9d. Novo na v7: os 9 personagens completos, monstros medonhos, Capítulo 6 e clima sombrio

**Direção de arte nova:** o jogo ficou **mais obscuro e medonho**. Continua estilizado (blocos, nada de gore realista), mas:
- a luz ficou mais fechada, com neblina mais grossa e vinheta escura nos cantos;
- tem ossos, crânios, velas derretidas, teias e manchas escuras no chão;
- os monstros têm olhos vermelhos brilhando no escuro.

Pense em "cemitério de desenho animado à meia-noite". **Brilho e emissão** (olhos, tochas, magias) são o que mais aparece nesse escuro: capriche neles.

### 9d.1 Os cinco personagens novos (`assets/personagens/<id>/`)

Mesmas regras da seção 6: pivô nos pés, frente para **−Z**, altura real em metros e as animações da seção 7.
O jogo já põe acessórios provisórios em blocos. Quando o modelo chegar, eles somem.

| id | Nome | Altura / silhueta | Cores (principal / detalhe) | O que precisa ficar legível |
|---|---|---|---|---|
| `eclipse` | Eclipse | **1,90 m**, esguio, ~0,6 m | violeta `#5B2A86` / azul-noite `#141A3A` | Capuz fundo com o rosto na sombra e **dois olhos brilhando**; lua crescente (pingente ou nas costas); adaga curva na mão direita |
| `joelho` | Joelho de Titânio | **1,85 m**, forte, ~0,8 m | aço `#9AA4AE` / amarelo `#F2C230` | **Joelheiras mecânicas enormes** com mola/pistão, brilhando em amarelo (é onde sai a força); botas pesadas |
| `prompt` | Prompt Supremo | **1,80 m**, médio, ~0,65 m | magenta `#E03CC8` / turquesa `#2FD9C8` | **Lápis/caneta gigante** (≈1 m) na mão direita, como uma lança; roupa com "glitch" (quadradinhos fora do lugar); de preferência **6 dedos numa das mãos** (piada dos erros de IA) |
| `elimar` | Elimar Gonzalez | **1,80 m**, médio, ~0,7 m | coral `#FF6F5E` / verde `#3DBE6A` | **Coqueteleira de metal** na mão direita, avental de bar, toalhinha no ombro; cinto com garrafinhas coloridas |
| `mister` | Mister do Sexo | **1,85 m**, ~0,7 m | dourado `#E8B838` / roxo `#5E2A8C` | Terno chamativo, óculos escuros, **megafone** na mão direita; corrente dourada; plaquinha/crachá "AO VIVO" piscando |

#### Como cada um joga (para as animações e efeitos combinarem)

**Eclipse — assassino das sombras**
- **Passiva "Pelas costas":** golpe por trás dá **×1,6** de dano.
  - Efeito `eclipse_costas` (r 0,8, 0,3 s): corte roxo em X.
  - Durante a "noite" (2 s depois do Passo e dentro do Apagão), todo golpe conta como "pelas costas".
- **Q — Passo Sombrio** (`tecnica`, ~0,3 s):
  - some e reaparece até 8 m à frente; efeito `eclipse_passo` (r 1,8) nos dois pontos;
  - deixa uma **sombra dele** no lugar de saída, que explode depois de 0,5 s: efeito `eclipse_sombra_explode` (r 2,4).
- **E — Apagão** (`especial`, ~0,6 s, braço para cima puxando a escuridão):
  - cria uma **cúpula de escuridão** de 7 m de raio por 8 s;
  - dentro dela, os monstros não enxergam ninguém e todo mundo bate +20%;
  - efeito de início `eclipse_apagao` (r 7); a zona em si é a cena `zona_apagao.tscn` (ver 9d.4).

**Joelho de Titânio — pancada de mola**
- **Passiva:** recebe 10% menos dano.
  - **Rolar carrega a mola por 3 s**: efeito `joelho_mola` (pequeno brilho amarelo nos joelhos).
  - O próximo golpe vira uma **voadora**: dano ×2, avança e atordoa; efeito `joelho_voadora` (r 1,4).
- **Q — Arranque** (`tecnica`, 0,3 s):
  - investida de joelho para frente em linha reta;
  - efeito `joelho_arranque` (r 1,6), rastro de faíscas.
- **E — Joelhada Orbital** (`especial`, animação longa de **~0,9 s**):
  - **sobe 7 m em 0,55 s** (o jogo levanta o modelo inteiro) e **cai de joelho em 0,3 s**;
  - efeitos: `joelho_alvo` (r 4,5, alvo vermelho no chão durante a subida) e `joelho_cratera` (r 4,5, cratera + poeira + tela tremendo);
  - a animação `especial` dele deve durar ~0,9 s: encolhe no ar e estica a perna para baixo.

**Prompt Supremo — desenhista de IA (desenhos que dão errado)**
- **Passiva "Referência":**
  - o último monstro que ele acertou vira a "referência"; efeito `prompt_referencia` (r 0,8, moldura de foto/quadradinho);
  - a cada 5 golpes sai um rascunho grátis por 5 s.
- **Q — Faz Eu de Novo** (`tecnica`, ~0,4 s, desenhando no ar com o lápis):
  - cria um **Rascunho**: cópia do monstro de referência, feita de papel/rabisco;
  - efeito `prompt_desenho` (r 1,2) quando nasce e `desenho_some` (r 1,0) quando some.
- **E — Erro de Anatomia** (`especial`, ~0,6 s):
  - desenha 3 criaturas **erradas de propósito**: braços demais, mãos com 7 dedos, pescoço comprido;
  - elas correm atrás dos monstros por 10 s.

**Elimar Gonzalez — bartender de suporte**
- **Passiva:**
  - quando ele pega comida, os amigos a até 6 m também se curam;
  - as receitas giram na ordem **maçã → melancia → amarga** (o HUD mostra qual é a próxima).
- **Q — Shake** (`tecnica`, ~0,35 s, chacoalha e arremessa):
  - joga um copo em arco que cai até 7 m à frente e estoura num raio de 2,6 m;
  - item voando `shake_maca` / `shake_melancia` / `shake_amarga` (ver 9d.5);
  - efeito no impacto com o **mesmo nome do item** (r 2,6):
    - maçã: verde, cura;
    - melancia: rosa/vermelho, velocidade + dano;
    - amarga: roxo/verde escuro, veneno e lentidão nos monstros.
- **E — Open Bar** (`especial`, ~0,7 s, abre os braços):
  - um balcão/área de bar de 5 m por 8 s; a cada 1 s sai um drink aleatório;
  - efeitos `elimar_openbar` (r 5, início), `openbar_cura`, `openbar_velocidade` e `openbar_amarga` (r ~1, cada drink);
  - zona: cena `zona_open_bar.tscn`.

**Mister do Sexo — coach de internet**
- **Passiva "Seguidores":**
  - monstro que morre logo depois de ele bater vira **seguidor** (máx. 10; cada um dá +3% de dano);
  - texto "+1 seguidor"; o HUD mostra "● AO VIVO · N seguidores".
- **Q — Aula Grátis** (`tecnica`, ~0,4 s, falando no megafone):
  - finca uma **placa de propaganda** no chão; os monstros perto vão bater nela;
  - depois de 5 s ela explode em "promoção": efeitos `mister_placa` (r 1,2, quando nasce) e `mister_promocao` (r 3,2, explosão de cupons/dinheiro).
- **E — Arrasta Pra Cima** (`especial`, ~0,7 s, mão arrastando para cima):
  - joga os monstros num raio de 6 m **para o alto** (eles flutuam 1,4 s);
  - transforma os seguidores em escudo; efeito `mister_arrasta` (r 6, seta gigante/onda dourada para cima);
  - o escudo aparece como bolha azul em volta do jogador (provisória).

### 9d.2 Aliados invocados (`assets/aliados/<tipo>/<tipo>.glb`)

Estados aceitos: `parado`, `andar`, `atacar` (e opcional `sumir`).

| tipo | O que é | Tamanho | Visual |
|---|---|---|---|
| `rascunho` | Desenho do Prompt (cópia do monstro de referência) | igual ao monstro copiado | Se **não** existir `aliados/rascunho`, o jogo usa o **modelo do próprio monstro**, 75% transparente. Ideal: um **shader de papel/rabisco** (linhas pretas tremendo, fundo branco-papel) que dê para aplicar em cima de qualquer monstro. Se fizer, salve como `assets/aliados/rascunho_material.tres`: o jogo já aplica por cima de qualquer modelo de rascunho. |
| `anatomia` | Erro de Anatomia | ~1,6 m | Criatura de papel com braços/dedos demais, desenhada torta; anda "errado" (pernas trocando de tamanho) |
| `placa` | Aula Grátis do Mister | 1,7 m de largura, ~2,1 m de altura | Placa em pé com moldura, texto "AULA GRÁTIS", luzes piscando; **não anda** |

### 9d.3 Monstros novos (`assets/monstros/<id>/`)

A "animação especial" toca no lugar de `atacar` se o modelo tiver uma com esse nome. O `preparar` toca durante o aviso.

| id | Nome | Altura | Cores provisórias | Como é / o que faz | Animações especiais |
|---|---|---|---|---|---|
| `rastejante` | Rastejante | ~1,1 m (rasteja de 4) | cinza-cadáver / terra | **Fica enterrado** (só aparece um montinho de terra) e sai do chão quando alguém chega perto. Saída dura 0,8 s | `surgir` (sai da terra; opcional), `bote` |
| `carnical` | Carniçal | ~1,7 m, curvado | pele pálida / vermelho | Magro, garras, costelas aparecendo. Com menos de 50% de vida entra em **frenesi** (o jogo pinta de vermelho, fica mais rápido) | `bote` |
| `morcego` | Morcego | ~0,5 m, asas de ~1,1 m | preto / olhos vermelhos | Vem em **bando de 3**, voa a 0,9 m do chão em zigue-zague | `andar` = bater asas (loop rápido) |
| `inchado` | Inchado | ~1,9 m, muito largo (~1,4 m) | verde-podre / amarelo-pus | Barriga enorme com bolhas. Corre até você, **incha e explode** (r 2,8). Deixa uma poça de pus por 6 s (zona `pus`) | `inchar` (incha tremendo, ~0,9 s) |
| `lamentadora` | Lamentadora | ~1,9 m (flutua) | branco-azulado translúcido | Mulher-fantasma de vestido rasgado, cabelo cobrindo o rosto. **Grito** em área (r 6) que deixa lento | `grito` (boca abre demais, braços para trás) |
| `olho` | Olho Vigia | ~1,2 m (flutua a 0,9 m) | carne / íris vermelha | Olho gigante com veias e tentáculos curtos. **Não anda.** Mira e solta um **raio em linha** de 14 m | `mira` (pupila contrai, brilha; usar como `preparar`) |
| `armadura` | Armadura Assombrada | ~2,3 m | ferro escuro / brasa nos olhos | Armadura vazia com escudo grande. **Bloqueia golpes pela frente** (só passa 30% do dano). Pisão em área (r 2,2) | `pisao` |
| `cova` | Cova Aberta | ~0,6 m (larga ~1,6 m) | terra / lápide cinza | **Não anda.** Túmulo com lápide rachada que **cospe rastejantes e zumbis** de tempos em tempos | `preparar` (terra tremendo) |
| `coveiro` | **O Coveiro** (chefe do Cap. 6) | **~4,0 m** | marrom-terra / brasa da lanterna | Coveiro gigante e curvado, chapéu velho, **pá enorme** numa mão e **lanterna** na outra (o jogo já põe uma luz laranja nela). Ataques: abre **covas** embaixo dos jogadores, joga a **lanterna** (fogo no chão), **investida** com a pá, chama mortos. Na fúria **apaga as luzes da fase** | `covas` (finca a pá no chão), `lanterna` (arremesso), `investida` |

**Morte dos monstros (novo):** agora o corpo **cai e afunda no chão** em vez de sumir.
- Se o modelo tiver uma animação `morrer` (uma vez, ~0,6 s), o jogo usa ela no lugar do tombo.
- Depois o corpo desce para dentro do chão em 1,2 s.

### 9d.4 Zonas no chão (`assets/efeitos/zona_<tipo>.tscn`)

Cena de **1 m de raio**, centrada na origem. O jogo escala para o raio real (x e z) e apaga quando acaba.

| tipo | Raio real | Duração | Visual pedido |
|---|---|---|---|
| `apagao` | 7 | 8 s | Cúpula de escuridão roxa semi-transparente, borda com névoa; estrelinhas/lua dentro. **Tem que deixar ver os monstros dentro** |
| `open_bar` | 5 | 8 s | Chão de bar: luzes coloridas girando, balcão/garrafas na borda |
| `pus` | 2,8 | 6 s | Poça verde-amarelada borbulhando |
| `cova` | ~1,6 | 1,2 s (aviso) | Terra se abrindo / mãos saindo (o dano sai no fim) |

### 9d.5 Itens voando (`assets/itens/<nome>/`)

| Nome | O que é | Tamanho |
|---|---|---|
| `shake_maca`, `shake_melancia`, `shake_amarga` | Copo de shake do Elimar (verde, rosa, roxo-escuro), com canudinho | ~0,35 m |
| `lanterna` | Lanterna do Coveiro, girando no ar, com chama dentro | ~0,8 m |

### 9d.6 Efeitos novos (`assets/efeitos/<nome>.tscn`, regras da seção 8)

Os efeitos dos personagens estão descritos em 9d.1. Os dos monstros:

| Nome | Quando | raio | duração |
|---|---|---|---|
| `rastejante_surge` | Rastejante/zumbi saindo da terra (terra voando) | 1,0 | 0,8 |
| `inchado_inchar` | Inchado começando a inchar (aviso) | 2,8 | 0,9 |
| `inchado_explosao` | Explosão do inchado (gosma verde) | 2,8 | 0,5 |
| `lamentadora_grito_aviso` | Aviso do grito (ondas brancas) | 6 | 0,8 |
| `lamentadora_grito` | Grito (anel de som se expandindo) | 6 | 0,5 |
| `emboscada` | Armadilha disparada (terra/ossos explodindo + "EMBOSCADA!") | 4 | 0,8 |
| `coveiro_cava` | Coveiro fincando a pá | 2 | 0,6 |
| `coveiro_cova_aviso` | Marca da cova no chão (**bem legível**) | 1,6 | 1,2 |
| `coveiro_maos` | Mãos de esqueleto saindo da cova | 1,6 | 0,6 |
| `coveiro_lanterna_aviso` | Onde a lanterna vai cair | 2,2 | 0,8 |
| `coveiro_lanterna` | Lanterna quebrando + fogo | 2,2 | 0,5 |

O **raio do Olho Vigia** usa a cena especial `assets/efeitos/olho_raio.tscn`, com as mesmas regras do raio giratório da seção 9c:
- feixe de 1 m ao longo de Z, centrado na origem;
- o jogo estica até 14 m;
- largura real de 0,9 m.

### 9d.7 Capítulo 6 — O Cemitério dos Esquecidos

- Mapa 76×46, ambiente **verde-escuro**, lápides tortas espalhadas.
- Não tem cristais azuis (só nesta fase), tem muitas covas e **emboscadas** (pontos que soltam monstros saindo da terra quando alguém pisa).
- **Peças de cenário (opcional):** se existir `assets/mapa/<nome>.glb`, o jogo já usa no lugar dos blocos provisórios (em todos os capítulos; lápide e cruz só no Cap. 6). Pivô na base, frente para −Z.

| Arquivo | O que é | Tamanho |
|---|---|---|
| `lapide.glb` | Lápide | 0,6 × 0,8 m |
| `ossos.glb` | Pilha de ossos com crânio | ~0,6 m |
| `velas.glb` | Grupo de 3 velas derretidas (com luz) | ~0,3 m |
| `teia.glb` | Teia de canto | 0,9 m |
| `cruz.glb` | Cruz de madeira torta | 1,4 m |

### 9d.8 Interface do clima sombrio (já está no jogo; pode melhorar)

- **Vinheta:** shader `assets/ui/vinheta.gdshader`.
  - Escurece os cantos o tempo todo.
  - Pulsa vermelho quando a vida fica abaixo de 35% (com batida de coração).
  - Fecha a tela durante a escuridão do Coveiro.
- Pode mandar uma textura de borda (`assets/ui/vinheta_borda.png`, 1920×1080, preto com transparência no meio, com rachaduras ou raízes nos cantos) que eu misturo.

### 9d.9 Sons novos (todos provisórios, sintetizados — pode trocar pelo mesmo nome)

| Grupo | Nomes |
|---|---|
| Personagens | `eclipse_passo`, `eclipse_sombra_explode`, `eclipse_costas`, `eclipse_apagao`, `joelho_mola`, `joelho_voadora`, `joelho_arranque`, `joelho_alvo`, `joelho_cratera`, `prompt_desenho`, `prompt_referencia`, `desenho_some`, `desenho_tapa`, `elimar_shake`, `vidro`, `elimar_openbar`, `mister_placa`, `mister_promocao`, `mister_arrasta`, `buff`, `bloqueio` |
| Monstros | `rosnado` (quando o monstro te vê; o jogo muda o tom pelo tamanho), `guincho` (morcego), `grito_lamentadora`, `lamentadora_grito`, `rastejante_surge`, `inchado_inchar`, `inchado_explosao`, `inchado_estoura`, `olho_carga`, `coveiro_cava`, `coveiro_maos`, `coveiro_lanterna`, `emboscada`, `escuridao` |
| Clima | `sussurro`, `gotejar`, `rangido`, `gemido` (tocam aleatoriamente longe do jogador), `coracao` (vida baixa) |
| Música (`assets/musica/`) | `ambiente` (vento e goteiras, em loop por baixo da música), `cemiterio` (caixinha de música triste do Cap. 6) |

### 9d.10 Prioridade sugerida para a v7

1. **Os 5 personagens novos** (modelo + `parado`/`andar`/`atacar`/`tecnica`/`especial`).
2. **Coveiro** e os monstros que mais aparecem: `carnical`, `rastejante`, `morcego`, `inchado`.
3. Zonas `apagao` e `open_bar`; efeitos `joelho_cratera`, `mister_promocao`, `inchado_explosao`.
4. `lamentadora`, `olho`, `armadura`, `cova`, aliados (`anatomia`, `placa`, shader de rascunho).
5. Cenário do cemitério e o resto dos efeitos.

## 9e. Ilha da Fome — o que o Claude já ligou e o que falta

Os 14 modelos que você mandou (`assets/monstros/<id>/<id>.glb`) **já estão no jogo**, nos capítulos 7 (Ato 1) e 8 (Ato 2), com todas as habilidades do seu PARA_CLAUDE.md. Ficou ótimo! Teste: `godot --headless -- --teste ilha`.

Decisões do Claude:
- **Dois chefes** usam os seus modelos maiores: **O Dono da Despensa** = `guardiao_despensa.glb` × 1,75 e **O Campeão da Arena** = `campeao.glb` × 1,45. Se quiser fazer modelos próprios, use `assets/monstros/dono_despensa/dono_despensa.glb` e `assets/monstros/campeao/campeao.glb` (mesmos clipes + `chuva`, `bloquear`, `investida` / `supremo`, `desafio`, `investida`). Se esse arquivo existir, o jogo usa ele sozinho (no tamanho real do modelo); se não, continua com o emprestado.
- O **Mímico** usa o clipe `disfarce` em loop enquanto finge ser baú; ao revelar toca `mordida`.
- Comida **falsa** (do Cozinheiro) usa o modelo do hambúrguer com brilho esverdeado.
- Quando o monstro morre o modelo fica parado no último quadro de `morrer` enquanto afunda.

O que **falta** (tudo tem um substituto provisório funcionando):
1. **Efeitos** `assets/efeitos/<nome>.tscn` (regras da seção 8): `prato_aviso`, `prato_quebra`, `pao_aviso`, `pao_explosao`, `catador_pega`, `faminto_come`, `ladrao_rouba`, `guarda_quebra`, `mimico_revela`, `cozinheiro_chuva`, `comida_falsa`, `armadilha_aviso`, `armadilha_dispara`, `desafio_inicio`, `desafio_marca`, `gladiador_golpe`, `apoiador_incentivo_aviso`, `apoiador_incentivo`, `campeao_supremo_aviso`, `campeao_supremo`.
2. **Zona** `assets/efeitos/zona_espinhos.tscn` (a armadilha no chão, raio 0,9 m — hoje são pontinhas de madeira).
3. **Itens voando** `assets/itens/prato/` (prato que o Cozinheiro joga) e a flecha verde do Atirador (`veneno`).
4. **Decoração** `assets/mapa/`: `palmeira.glb`, `caixa.glb` (caixa de comida quebrada) para o cap. 7; `arvore.glb`, `tronco.glb` para o cap. 8. Hoje são bloquinhos.
5. **Chão e paredes** de praia/areia e de floresta (hoje é o chão da masmorra pintado de laranja / verde).
6. **História**: as falas de introdução e final dos capítulos 7 e 8 são provisórias — o grupo pode escrever.

## 9f. v9 — o que o Claude recebeu da sua v8 e o que falta

Recebi o `ScaryBoys-v8-Completo-Windows.zip`. Veio só o .exe, então o Claude tirou os arquivos de dentro dele e colocou no projeto:
- **modelos:**
  - personagens Eclipse, Elimar, Joelho, Mister e Prompt;
  - monstros Carniçal, Coveiro, Inchado, Morcego e Rastejante;
  - cenário palmeira, caixa, árvore e tronco;
  - itens prato e veneno;
- os ~28 efeitos e as zonas espinhos, apagão e open bar;
- o shader de areia e floresta. Agora o capítulo escolhe o estilo pela uniform `estilo` (0 pedra, 1 praia, 2 floresta), não mais pela cor;
- a sua cena de conferência virou `ferramentas/Galeria_Efeitos_Ilha.tscn`.

A mudança na `scenes/main.tscn` (o atalho de teste "praia/floresta") **não** entrou, pra não mexer no menu do jogo.

**Da próxima vez, mande o projeto em zip** (as pastas `assets/...` com os .glb e .tscn originais), além do .exe.

**Modelos que o Claude fez** (no estilo de bloquinhos com textura de pixel), com `ferramentas/modelos_claude.gd`: zumbi, arqueiro, aranha, bruto, ninho, chefe (Guardião), matriarca e coroado. Se quiser refazer algum, é só substituir o .glb com os mesmos clipes.

Os clipes extras que o código já usa quando existem:
- `bote` (zumbi, aranha);
- `pisao` (bruto e chefes);
- `investida`, `rajada` (Guardião);
- `salto`, `teia` (Matriarca);
- `chuva_fogo`, `espiral` (Coroado);
- `cria` (ninho).

**Ainda sem modelo:**
- **personagens:** `raquetador` e `tatame`;
- **monstros:** `fantasma`, `golem`, `cultista`, `eco`, `lamentadora`, `olho`, `armadura`, `cova`;
- **chefes:** `gigante` e `sombra`;
- **opcional:** `dono_despensa`, que hoje usa o guardião maior.

**Sons:** cada personagem agora tem `golpe_<id>_a.ogg` e `golpe_<id>_b.ogg` (provisórios, sintetizados). Pode trocar pelo mesmo nome.

## 9g. v10 — o que o Claude recebeu da v9 "Blocos" e o menu novo

O `ScaryBoys-v9-Blocos-Assets.zip` entrou inteiro em `assets/personagens` e `assets/monstros`:
- os 36 GLB;
- o `devorador.tscn` e o `palito.tscn`;
- Raquetador e Tatame com modelo próprio;
- todos os monstros que faltavam.

Os 12 testes passam com eles. Os sons de golpe ficaram os do Claude (os seus eram os mesmos, só recodificados).

**Menu novo** (só código, sem arte nova), nos scripts de `scripts/ui/`:
- `tela_personagens.gd`: vitrine 3D e ficha do personagem;
- `mapa_mundo.gd`: mapa desenhado por código;
- `tutorial.gd`: guia do Capítulo 1;
- `preview_3d.gd`: a vitrine 3D;
- `fichas.gd`: textos das fichas e posição de cada capítulo no mapa.

**Se quiser caprichar na arte do menu (opcional):**
- `assets/ui/mapa_fundo.png` (1010×730): uma ilustração do mapa. Os lugares ficam nas posições de `MUNDO` em `fichas.gd`, por exemplo cap1 = (0,11; 0,57) do tamanho.
- `assets/ui/retratos/<id>.png`: retratos quadrados que substituem o `elenco.png`.

## 9h. v11 — habilidades Q/R/E, armas na mão e itens únicos de chefe

**O que o Claude fez (só código):**
- Cada personagem escolhe 3 habilidades na tela de heróis: [Q] e [R] normais, [E] forte. Lista em `scripts/kits/habilidades.gd`.
- 9 habilidades novas (uma por personagem) e 6 universais.
- Tipo novo de peça, a **arma**: espada, machado, martelo, adaga ou lança. Ela aparece na **mão esquerda** (osso `PulsoL`; no Devorador e no Palito, a ponta do nó `BracoE`).
- 8 **itens únicos de chefe** (raridade "Único", vermelho). Os nomes estão em `Itens.UNICOS` (`scripts/autoload/itens.gd`).

**Pedidos de arte (todos opcionais, o jogo já funciona sem):**
1. **Armas:** `assets/itens/arma_<visual>/arma_<visual>.glb`, com `<visual>` = espada, machado, martelo, adaga ou lanca.
   - Estilo blocado, igual aos personagens, com ~1 m de comprimento (a adaga ~0,5 m).
   - **Cabo na origem (0,0,0) e lâmina apontando para +Y.** O jogo gira e coloca na mão sozinho.
   - Sem animação. O brilho da raridade é aplicado por código só no modelo provisório, então se puder faça uma versão neutra.
2. **Efeitos** dos itens de chefe e das habilidades novas, em `assets/efeitos/<nome>/<nome>.tscn`, como os outros da seção 6:
   - `chefe_onda` (onda de choque do Martelo);
   - `coroado_explosao` (já existe; é reaproveitado na Coroa das Cinzas);
   - `granada` (Bomba Caseira);
   - `meteoro` (Chuva de Meteoros);
   - `furia` (Fúria Total);
   - `garras_gigantes` (brilho nas garras do Palito).
3. **Ícones** 128×128 para a lista de habilidades (opcional): `assets/ui/habilidades/<id>.png`. Os ids são tecnica, extra, grito, granada, lanche, escudo, especial, meteoro e furia; para extra, use `extra_<personagem>.png`.

## 9i. v12 — o Claude fez a arte que faltava por código

Os efeitos sem cena, os objetos arremessados e os ícones das habilidades agora são desenhados por código
(`scripts/efeito_codigo.gd` e `scripts/ui/icone_habilidade.gd`). Os pedidos da seção 9h continuam valendo, mas são
**opcionais**: qualquer arquivo que você entregar no caminho certo substitui o desenho do código sozinho.

## 9j. v13 — as 90 habilidades da expansão viraram opções

Cada personagem ganhou 10 habilidades novas (7 técnicas para [Q]/[R] e 3 especiais para [E]), todas funcionando,
para o grupo testar e decidir quais ficam. A lista completa, com o que cada uma faz no jogo, está em
`jogo/HABILIDADES_EXPANSAO.md`. No menu F1: `habs` lista e `hab q 3` / `hab e 9` equipa na hora.

Mecânicas novas que vieram junto (podem ser usadas por outras habilidades):
- monstros: **vulnerável** (+30% de dano recebido), **fraco** (bate 35% menos), **ligados** (40% do dano passa pro outro),
  **legenda** (o próximo efeito dura o dobro), **revisão** (repete metade do dano levado), revelar e tirar bônus;
- jogador: avanço rápido, guarda (desvia/contra-ataca/absorve), próximo golpe turbinado, ficar firme (sem empurrão/lentidão),
  buff de **defesa** e limpeza de veneno/lentidão;
- zonas coloridas novas e a **barreira**, que some com os disparos dos monstros.

Arte opcional para o Codex: um ícone por habilidade em `assets/ui/habilidades/x_<personagem>_<nº>.png` (64×64) e efeitos
com os nomes que aparecem em `expansao.gd` (ex.: `constelacao_aura`, `mare_onda`, `pogo_onda`). Sem arquivo, o código desenha.

## 9k. Os 36 poderes novos do SB-Poderes

Do PDF "SB-Poderes" (Oficina de Poderes) entraram os 4 poderes "IDEIA" de cada personagem (hoje cada um vai na tecla da
sua categoria, ver 9l). Lista e números em `jogo/HABILIDADES_SB_PODERES.md`; código em `jogo/scripts/kits/poderes.gd`
(id `p_<personagem>_<nº>`). No menu F1: `habs` lista e `hab q p1` / `hab e p4` equipa.

Peças novas que vieram junto:
- jogador: guarda com reação própria e só de frente (`hab_guard_custom`), escudo que reage ao quebrar, contagem de golpes recebidos,
  resposta do anfitrião (`hab_feedback`: reembolso do Cupom e do Ctrl + Z);
- monstros: **preso** (`pregar`: não anda e gira devagar), **cego** (`cegar`: só acha quem está colado), **cupom**
  (quem derruba recupera recarga) e `bleeding` sincronizado (Mil Cortes de Papel procura quem sangra);
- iscas novas: `sombra` (cópia do Eclipse), `pizza` (Última Fatia) e `gigante` (boneco do Prompt); desenhos podem ficar gigantes;
- zonas novas: `gelo`, `vip`, `brasas`.

Arte opcional: ícones em `assets/ui/habilidades/p_<personagem>_<nº>.png` (64×64) e efeitos com os nomes de `poderes.gd`
(ex.: `prato_feito`, `lua_minguante`, `britadeira_onda`, `ultima_fatia_impacto`). Sem arquivo, o código desenha.

## 9l. Teclas por categoria e as 15 defesas novas

Cada tecla tem uma categoria: **[Q] Dano, [R] Defesa, [E] Controle**. Toda habilidade (técnica, especial, extra, SB-Poderes,
expansão, defesas novas e universais) tem a sua em `jogo/scripts/kits/categorias.gd` e só pode ser equipada na tecla dela.
Acabou a regra de "1 especial": vale qualquer uma, desde que na tecla certa. As universais continuam valendo pra todos.

As 15 defesas novas (5 para Devorador, Joelho de Titânio e Mestre do Tatame) estão em `jogo/scripts/kits/defesas.gd`
(id `d_<personagem>_<nº>`). No menu F1: `habs` lista e `hab r d1` equipa. Teste: `--teste defesas`.

Peças novas: reação ao dano (`hab_damage_fn`), provocação por jogador (`request_taunt`: os monstros só atacam ele;
com honra batem 50% mais fraco), guarda-costas entre jogadores (`request_guardian` / `take_shared`), rolada mais longa
(`hab_oil_t`) e zonas `parede` (segura monstros e projéteis) e `dojo` (projétil perde metade da força).

Arte opcional: ícones em `assets/ui/habilidades/d_<personagem>_<nº>.png` (64×64) e efeitos com os nomes de `defesas.gd`
(ex.: `marmita_cura`, `placas_escudo`, `dojo_aura`). Sem arquivo, o código desenha.

## 9m. Santuário da SB (no código: acampamento)

Ilha de dia entre as missões (índice de capítulo -1, `Data.ACAMPAMENTO`). Estações com [F]: Mesa de Mapas, Vestiário, Fogueira (chamar amigos), Totem do Treino, 5 Bonecos de Treino (monstro "boneco") e 5 Espaços Reservados para novidades. Código em scripts/acampamento.gd. Arte que ajudaria: mesa, guarda-roupa, fogueira, barracas, boneco de palha (assets/monstros/boneco/boneco.glb).

## 10. Estrutura de pastas do projeto

```
scary-boys/                     repositório GitHub winihyrts/scary-boys
├── PARA_CODEX.md               este documento
├── docs/capturas/              capturas da gameplay
└── jogo/                       projeto Godot (abra jogo/project.godot)
    ├── project.godot
    ├── scenes/main.tscn
    ├── data/capitulos.json     história e mapas em texto
    ├── assets/                 ← SUA ARTE ENTRA AQUI (seção 6)
    └── scripts/
        ├── autoload/data.gd    personagens (nomes, cores), controles, progresso
        ├── autoload/net.gd     multiplayer
        ├── main.gd             menus
        ├── world.gd            partida: mapa, câmera, HUD, efeitos (fx_named)
        ├── player.gd           personagem do jogador
        ├── kits/               poderes de cada personagem
        ├── enemy.gd            monstros
        ├── projectile.gd       flecha
        ├── pickup.gd           comidas (maçã/hambúrguer/pizza) e vida
        ├── model_slot.gd       encaixe de modelos e animações
        └── test_runner.gd      testes e conferência da arte
```

---

## 11. Como testar a sua arte

1. Instale o **Godot 4.6.1** e abra `jogo/project.godot`. O Godot importa os arquivos novos sozinho.
2. Coloque os arquivos nos caminhos da seção 6.
3. Aperte **F5** e jogue sozinho para ver o resultado.
4. Para um relatório automático do que foi entregue, rode na pasta `jogo`:

```bash
godot --headless -- --teste arte
```

O relatório diz, para cada personagem, monstro, item, efeito, textura e retrato:
- se o arquivo **existe e carrega**;
- o **tamanho do modelo em metros** (para conferir a escala com a seção 5);
- quais **animações estão faltando**.

O encaixe já foi testado com um modelo de teste: ele substituiu a forma provisória, as animações trocaram, a peça `Garras` foi encontrada e um efeito com `raio`, `cor` e `duracao` recebeu os valores.

---

## 12. Ordem sugerida de produção

1. **Devorador e Palito:** modelo + animações da seção 7 + nó `Garras` no Palito.
2. **Zumbi, Arqueiro e Guardião:** com `preparar` bem visível, principalmente no chefe.
3. **Chão e parede:** `chao.png` e `parede.png`.
4. **Efeitos:** primeiro `chefe_aviso` e `rodizio_tremor` (os que mostram área de perigo).
5. **Itens:** maçã (vale 1), hambúrguer (vale 2), pizza (vale 3), vida (cruz verde brilhante, cura 10) e flecha. Hoje são feitos de formas simples no código; um modelo em `assets/itens/<tipo>/` substitui automaticamente. Tamanho na tela: uns 0,6–0,8 m, flutuando a 0,55 m do chão.
6. **Retratos** dos 9 personagens para a sala.
7. Depois: os outros sete personagens, conforme o Claude for criando os poderes.

Em cada entrega, mande junto: a lista de arquivos, o caminho de cada um, a altura do modelo e o nome das animações.

---

## 13. Sobre o projeto-fonte

- O pacote `scaryboys-projeto-fonte.zip` traz o projeto completo do jogo (pasta `jogo/`), este guia e as capturas, para consulta.
- No GitHub, o código está no repositório **winihyrts/scary-boys**, branch `main`. As versões jogáveis ficam em Releases.
- O jogo é original: nome, personagens, monstros e visual são do grupo. A inspiração é o gênero de ação em masmorras com câmera de cima. Não copie modelos, texturas ou o visual de outros jogos.
