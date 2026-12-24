# Scary Boys — instruções de arte (modelos, texturas e animações)

> Cole este texto no começo de um chat novo. Ele explica como a arte do jogo é feita hoje,
> para quem continuar fazer peças que encaixem sozinhas no jogo, sem mexer em programação.

## 1. O jogo

- **Scary Boys:** dungeon crawler cooperativo (1 a 4 jogadores), visto de cima, para PC. Feito no **Godot 4.6**, com o renderizador **Compatibility** (OpenGL).
- **Visual:** inspirado no estilo de blocos de dungeon crawlers como Minecraft Dungeons, mas **original**. Não copie personagens, texturas, logos nem modelos de nenhum jogo existente.
- **Elenco:** 9 heróis baseados num grupo de amigos (Devorador, Palito, Tatame, Eclipse, Raquetador, Joelho, Prompt, Elimar e Mister), mais uns 35 monstros e chefes.
- **Clima:** masmorra sombria com tochas, tom de terror leve e humor.

## 2. Câmera: o que aparece na tela

- **Posição:** câmera fixa em perspectiva (45°), 17 m acima e 11 m atrás do jogador, inclinada ~57° para baixo. Ela nunca gira: o norte do mapa fica sempre para cima.
- **Tamanho na tela:** um herói ocupa só **80–110 px de altura** numa tela de 1600×900.
- **O que importa:** silhueta, cores fortes e formas grandes. Detalhe fino some.
- **O que mais aparece:** o topo da cabeça, os ombros e a frente. Embaixo do queixo e a sola dos pés quase não aparecem.

## 3. Modelagem

**Estilo:**
- Tudo feito de **blocos (caixas)**, como bonecos de brinquedo: cabeça cúbica grande, tronco, braços e pernas retangulares.
- Acessórios também em blocos (garras, raquete, coqueteleira, joelheira, megafone…).
- Nada de superfícies lisas e arredondadas ou de alta resolução.

**Regras técnicas:**

| Regra | Valor |
|---|---|
| Formato | **`.glb`** (preferido), `.gltf` ou `.tscn` |
| Unidade | metros, Y para cima |
| Pivô (origem) | **no chão, entre os pés** |
| Frente do modelo | **+Z** (no Blender: virado para −Y). O jogo gira 180° sozinho |
| Transformações | aplicadas antes de exportar (escala 1, rotação 0) |
| Triângulos | herói até ~8 mil · monstro até ~5 mil · chefe até ~15 mil · item até ~1 mil |
| Materiais | 1 a 2 por modelo |

**Altura dos heróis (em metros, tamanho real):**

| Herói | Altura | Cores | Detalhe que precisa aparecer |
|---|---|---|---|
| Devorador | 1,85 m, largo e redondo | laranja / vinho | barrigão; cresce até 2× durante o jogo |
| Palito | 2,05 m, muito magro | ciano / marfim | unhas enormes na mão direita (nó `Garras`) |
| Tatame | 1,80 m, atarracado | branco / preto | kimono branco, faixa preta, pés descalços |
| Raquetador | 1,85 m, atlético | verde-limão / branco | faixa na cabeça, raquete na mão direita |
| Eclipse | ~1,85 m | violeta / azul-escuro | sombras, lua |
| Joelho | ~1,85 m | aço / amarelo | joelheira mecânica com mola |
| Prompt | ~1,85 m | magenta / turquesa | tema de desenho e imagem de IA |
| Elimar | ~1,85 m | coral / verde | vende bebidas, coqueteleira |
| Mister | ~1,85 m | dourado / roxo | vende cursos, megafone |

**Monstros:**
- Entram já no **tamanho real**. Exemplos: zumbi ~1,85 m, aranha ~0,6 m, bruto ~2,6 m, chefe Guardião **~4 m**.
- O jogo não aumenta o modelo do monstro.

## 4. Esqueleto (heróis)

Os heróis atuais usam um esqueleto simples de **12 ossos**, com estes nomes exatos:

```
Base ─ Peito ─ Cabeca
             ├ BracoR ─ PulsoR ─ Objeto
             └ BracoL ─ PulsoL
       ├ PernaR ─ CanelaR
       └ PernaL ─ CanelaL
```

- **`PulsoL`:** o jogo prende a arma equipada (espada, machado, martelo, adaga, lança) nesse osso. Mantenha o nome.
- **`Objeto`:** osso do acessório que o personagem segura (raquete, coqueteleira…).
- **Monstros** podem ter só nós com os mesmos nomes (Base, Peito, Cabeca, BracoL/AntebracoL, PernaL/CanelaL…), animados direto, sem esqueleto.
- **Limite:** até ~40 ossos.

## 5. Texturas

- **Estilo:** **pixel art de blocos**, cores chapadas com pouca sombra pintada. A luz do jogo já escurece.
- **Tamanhos usados hoje:**
  - heróis: 2 PNG de **256×256** (`<id>_0.png` e `<id>_1.png`);
  - monstros: PNG minúsculos de **16×16** por peça (`<id>__albedo.png`, `albedo2`…), como blocos de Minecraft.
- **Filtro:** a textura deve ficar nítida, com pixels marcados e sem borrão.
- **Material:** só cor base (albedo). Emissão (brilho próprio) funciona bem para olhos, garras, runas e efeitos.
- **Não funcionam no Compatibility:** reflexos sofisticados, SSAO, SSR, GI e névoa volumétrica. O glow também está desligado.
- **Entrega:** PNG embutido no `.glb` ou ao lado dele na mesma pasta.

## 6. Animações

- **Onde ficam:** dentro do mesmo `.glb`, num AnimationPlayer.
- **Ritmo:** 30 fps. O jogo faz a transição entre animações sozinho (0,15 s).
- **Nomes:** o jogo acha cada animação pelo nome. Pode ser em português (de preferência) ou em inglês.
- **Movimento:** curto, exagerado e bem legível de cima, no estilo "boneco de brinquedo". Os membros giram nas juntas e não se deformam.
- **Sem lógica dentro da animação:** nada de eventos ou scripts. O jogo controla o tempo de tudo.

**Heróis:**

| Nome | Inglês aceito | Repete? | Quando / duração |
|---|---|---|---|
| `parado` | idle | sim | sem se mover (respiração leve) |
| `andar` | walk, run | sim | andando |
| `atacar` | attack | não | golpe básico, **0,3–0,45 s** |
| `rolar` | roll, dodge | não | rolamento, **0,28 s** |
| `dano` | hit | não | apanhou, ~0,25 s |
| `caido` | down, death | sim | caído esperando ajuda |
| `tecnica` | skill | não | habilidade [Q]/[R], ~0,3–0,5 s |
| `especial` | special, ultimate | não | habilidade forte [E], ~0,5–1 s |
| `comer` | eat | não | Devorador comendo |

**Monstros:**

- **Básicas:** `parado`, `andar`, `preparar` (carregando o golpe, repete), `atacar` e `dano`.
- **Opcionais:** `bote`, `correr`, `investida`, `rajada`, `salto`, `teia`, `chuva`, `espiral` e `teleporte`, conforme o monstro.
- **Tempo do `preparar`:** é o aviso do golpe. Zumbi 0,45 s, arqueiro 0,6 s, chefe 1,0 s.
- **Morte:** o monstro some na hora, com efeito de cubinhos. Não precisa de animação de morte.

## 7. Onde salvar (o jogo troca sozinho)

```
jogo/assets/personagens/<id>/<id>.glb     ex.: personagens/palito/palito.glb
jogo/assets/monstros/<tipo>/<tipo>.glb    ex.: monstros/zumbi/zumbi.glb
jogo/assets/itens/arma_<tipo>/arma_<tipo>.glb   espada, machado, martelo, adaga, lanca
jogo/assets/efeitos/<nome>.tscn           efeitos (ver abaixo)
jogo/assets/ui/habilidades/<id>.png       ícones de habilidade, 64×64
jogo/assets/ui/retratos/<id>.png          retratos da tela de heróis
```

- **Ajuste sem código:** se o modelo ficar grande, pequeno, virado ou afundado, crie um `config.json` na pasta:

  ```json
  { "escala": 1.0, "rotacao_y": 180, "altura": 0.0 }
  ```

- **Sem arquivo:** o jogo usa o desenho provisório feito por código. Arte nova é sempre opcional e substitui o provisório.

## 8. Efeitos visuais (opcional)

- **Formato:** cada efeito é uma cena `assets/efeitos/<nome>.tscn` posta no chão.
- **Variáveis:** o jogo preenche `raio` (metros), `cor` e `duracao` (segundos), se a cena tiver essas variáveis.
- **Fim:** a cena se apaga sozinha (`queue_free()`) no fim.
- **Como fazer:** com `CPUParticles3D`, malhas *unshaded* com transparência e emissão, e no máximo ~60 partículas.
- **Lista de nomes:**
  - os efeitos antigos estão no arquivo **PARA_CODEX.md**;
  - os das 90 habilidades novas estão em `scripts/kits/expansao.gd` (ex.: `constelacao_aura`, `mare_onda`, `pogo_onda`).

## 9. O que mais falta (prioridade)

1. **Ícones 64×64** para as 90 habilidades novas:
   - nome do arquivo: `x_<personagem>_<nº>.png`, por exemplo `x_palito_08.png`;
   - lista completa em `HABILIDADES_EXPANSAO.md`.
2. **Animações `tecnica` e `especial` próprias** para cada herói (hoje várias são genéricas).
3. **Efeitos com arte** para os avisos de chefe e as especiais.
4. **Modelos 3D das armas** (espada, machado, martelo, adaga, lança). Hoje são blocos feitos por código.
