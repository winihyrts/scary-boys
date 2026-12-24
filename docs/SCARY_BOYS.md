# Scary Boys (SB) — guia de desenvolvimento para o Claude

Claude, você cuida da programação do mod de Minecraft. O Codex ajuda com ideias, texturas, ícones e outros recursos visuais. O grupo decide o que fica depois de jogar. Leia este guia antes de escolher bibliotecas ou criar sistemas. Se já existir código, confira a versão, o carregador de mods e as convenções do repositório primeiro.

## O que o grupo quer jogar

Cada jogador assume os poderes de um personagem inspirado em um amigo. A graça é reconhecer a pessoa pelo que acontece na partida. Imagine alguém com a fome cheia devorando mais um bife só pra crescer. O outro vira de lado e some. A barrigada acerta mesmo assim. Agora tem três unhas enormes saindo do nada e o gigante precisa correr. É esse tipo de história que a gente quer ouvir no Discord.

**Já decidido pelo grupo** — Minecraft, nome Scary Boys, sigla SB, nove inspirações, poderes utilizáveis pelos jogadores e interação com mobs e amigos. O primeiro personagem come, cresce e ganha força. O segundo fica invisível e cria garras ao sofrer um ataque de mob ou jogador. Os demais giram em torno de jiu-jítsu, sombras, tênis, joelho, desenhos e imagens de IA, venda de bebidas e venda de cursos.

**Propostas para testar** — os apelidos, exceto os nomes indicados pelo grupo, o identificador técnico `scaryboys`, comandos, controles, números, golpes adicionais e ordem das entregas. Use Elimar Gonzalez como grafia provisória da última versão ditada. Os títulos são fáceis de trocar na tradução. Evite registrar dados pessoais dos amigos no código ou nas descrições públicas.

**Em aberto** — edição, versão, carregador de mods e ambiente de hospedagem. Se o repositório continuar vazio, pergunte de uma vez qual Minecraft a turma usa e se já existe um servidor ou modpack. Se todos jogarem Java no PC e não houver restrições, sugira Java Edition 1.21.1, JDK 21 e Fabric com Fabric API. Confira a compatibilidade das versões antes de fixá-las. Se usarem Bedrock, reavalie os controles, a escala e a renderização com as APIs de add-ons. Não comece um projeto Java por suposição.

## Primeira partida

1. Dois jogadores entram no mesmo mundo. Cada um escolhe um personagem com `/sb escolher devorador` ou `/sb escolher palito`. Permita escolhas repetidas. Sem escolha, o jogador mantém o comportamento normal do Minecraft.
2. `/sb lista` mostra os disponíveis. `/sb info` explica o poder atual, os controles e o recurso acumulado. `/sb sair` remove o conjunto de poderes. Sugestão para testes de balanceamento, bloquear troca e saída por 10 s depois de causar ou receber dano de combate.
3. No Java, sugerir G para técnica e V para especial, ambos remapeáveis. A passiva acontece sozinha. Exibir temporariamente na barra de ação algo como **SB • Fome de Poder 4/6 | Barrigada pronta | Especial 18 s**. Mostrar o motivo quando um golpe falhar.
4. O jogador vê o efeito dos próprios poderes, o adversário entende quando pode reagir e um terceiro jogador enxerga a mesma cena. Quem morre volta com a escolha preservada e sem vantagens temporárias.

Todos os valores abaixo são iniciais. Dois pontos de dano correspondem a um coração antes das reduções. Tempos em segundos de jogo, distâncias em blocos. O relógio de recarga começa ao ativar com sucesso. Uma tentativa sem alvo ou espaço válido não consome recurso. Um golpe lançado que o adversário esquiva consome a recarga.

## Os nove personagens

### 1. O Devorador · `devorador`

A decisão é gastar o que comeu agora ou guardar para virar gigante.

- **Fome de Poder** — pode comer mesmo de barriga cheia. Ao terminar um alimento, ganha uma carga por vez, até seis. Cada carga dá 5% de tamanho e 5% de dano corpo a corpo adicional sobre a base. Com seis, chega a 1,30× e +30%. Após 20 s sem comer, perde uma carga a cada 5 s. Interromper a mastigação não conta. Preserve recipientes e efeitos normais do alimento.
- **Barrigada (G)** — gasta duas cargas e avança até quatro blocos. Empurra quem estiver no caminho e causa quatro pontos uma vez por alvo. Para na parede. Recarga de 8 s.
- **Rodízio Infinito (V)** — com seis cargas, consome todas e assume escala 1,8× com +30% de dano por 10 s. Cada pouso após um salto voluntário gera uma onda de raio quatro, com seis de dano e intervalo mínimo de 2 s. Recarga de 60 s. Durante o especial, suspender o ganho de cargas. No fim, voltar à escala anterior ao mod.
- **Como responder** — fugir para uma passagem baixa ou sair do raio antes de ele cair. Mostrar o chão tremendo com partículas, sem quebrar a construção.
- **Caso crítico** — se o teto impedir crescimento passivo, guardar a carga e aplicar só a escala que cabe. Para o especial, exigir espaço total antes de gastar. Conferir câmera, alcance, colisão, armadura e portas. Frase de falha sugerida *O rodízio não cabe aqui.*

### 2. Palito Fantasma · `palito`

A piada é que ele some de perfil. E quem consegue acertar descobre por que ele nunca corta as unhas.

- **Unha Retrátil** — receber dano efetivo de um mob ou outro jogador, inclusive por flecha com dono, abre as garras por 6 s. Queda, fogo ambiental, dano próprio e golpe totalmente bloqueado ficam de fora. Outro acerto renova a duração, sem empilhar bônus.
- Com garras, ataque de mão vazia ganha três pontos extras e aplica um ponto de sangramento por segundo durante 3 s. Renovar o tempo sem criar várias instâncias. Sangramento não dispara novas garras nem outros efeitos em cadeia.
- **De Perfil (G)** — animação rápida de virar de lado e invisibilidade por até 5 s. Recarga de 14 s. Para o protótipo, use ativação manual. Calcular o perfil em relação a cada observador fica para depois. Ocultar nome, itens e armadura dos adversários durante o efeito. Manter colisão e passos audíveis. Mobs comuns perdem o alvo e podem recuperá-lo ao fim. Ao atacar ou receber dano, reaparecer. Se apanhou, mostrar as garras imediatamente.
- **Manicure Atrasada (V)** — exige garras abertas e um alvo visível a até quatro blocos. Desaparece e executa três cortes ao longo de 1,2 s, total de nove pontos antes de proteção. Recarga de 45 s. Para o primeiro teste, usar três efeitos visuais com um único acerto final para evitar conflito com a invulnerabilidade após dano. Cancelar se perder o alvo ou se uma parede separar os dois. Sempre restaurar a visibilidade.
- **Como responder** — ouvir os passos, atacar em área e manter distância até as garras sumirem. Na primeira versão, testar especialmente a combinação invisibilidade + barrigada.

### 3. Mestre do Tatame · `tatame`

- **Guarda** — agachado e de mãos vazias, reduz em 25% o empurrão frontal. A faixa aperta quando a guarda está ativa.
- **Queda (G)** — a até 2,5 blocos, derruba o oponente por 0,8 s e causa quatro de dano. Recarga de 9 s. Simular a queda com lentidão e animação, mantendo a câmera sob controle do jogador.
- **Mata-Leão (V)** — canaliza por 1,5 s em alcance curto. Se concluir, causa seis de dano que ignora armadura comum. Escudo frontal pode impedir o início. Um terceiro pode interromper acertando o lutador. Recarga de 50 s.
- **Limite** — chefes recebem apenas dano normal. Após a queda, conceder 4 s de imunidade a novo controle do grupo. Testar dois lutadores tentando prender o mesmo alvo.

### 4. Eclipse · `eclipse`

- **Olhos da Noite** — enxerga melhor com luz local de até sete. Mostrar uma lua acesa quando a sombra for utilizável.
- **Passo Sombrio (G)** — salta entre dois pontos escuros a até oito blocos. Recarga de 8 s. Começar com destino visível, chão firme e espaço livre. Atravessar uma parede fina fica como melhoria opcional para mundos com permissões compatíveis.
- **Apagão (V)** — cria uma noite local de raio 12 por 10 s. Dentro dela, o Eclipse pode iniciar e terminar saltos mesmo sob o sol. Recarga de 60 s. Aplicar visual escuro leve e partículas na borda, mantendo o horário do servidor intacto.
- **Como responder** — iluminar o destino fora do Apagão ou sair da área. Testar sob sol, caverna, lava e limite de região carregada.

### 5. Raquetador · `raquetador`

- **Rali** — cada rebatida bem-sucedida acumula uma carga, até três. Após 8 s sem rebater, perde a sequência.
- **Raquetada (G)** — janela frontal de 0,4 s para devolver uma flecha ou bola de fogo na direção da mira. Se não houver projétil, empurra um inimigo a dois blocos. Recarga de 2 s. Priorizar o projétil mais próximo e atualizar seu responsável.
- **Saque a 300 por Hora (V)** — lança uma bola que explode em raio três, com seis de dano mais dois por carga consumida. Recarga de 35 s. Preservar blocos e sinalizar a trajetória.
- **Teste divertido** — dois Raquetadores conseguem jogar tênis com a mesma bola. Limitar a cinco devoluções por projétil e limitar sua velocidade. No fim ele estoura em confete, sem duplicar munição.

### 6. Joelho de Titânio · `joelho`

- **Mola Mecânica** — a joelheira absorve até quatro pontos de dano de queda e guarda uma carga de mola por 10 s quando absorve dano.
- **Arranque (G)** — impulso de cinco blocos na direção da mira, ou sete com a mola carregada. Consome a carga. Recarga de 7 s. Um uso aéreo até tocar o chão.
- **Joelhada Orbital (V)** — sobe até cinco blocos, marca o ponto de impacto e desce. O centro recebe dez de dano, a borda a quatro blocos recebe quatro. Recarga de 45 s. Desenhar a cratera com partículas. O próprio golpe protege da queda e não recarrega a mola.
- **Como responder** — sair do círculo durante o aviso de 1 s. Em espaço baixo, cancelar antes da subida. Testar se a proteção de queda desaparece depois da aterrissagem.

### 7. Prompt Supremo · `prompt`

- **Banco de Referências** — ao mirar por 1 s em uma criatura ou jogador a até oito blocos, memoriza um modelo para a próxima invocação. Mostrar uma moldura de seleção.
- **Faz Eu de Novo (G)** — cria uma caricatura do modelo por 8 s. Ela distrai mobs próximos, tem um coração e se desfaz em pixels no primeiro golpe. Recarga de 15 s. Se o modelo não for compatível, usar um boneco de papel com um rosto rabiscado.
- **Erro de Anatomia (V)** — três desenhos com mãos extras perseguem o inimigo marcado por 10 s. Cada um bate no máximo uma vez a cada 2 s por um ponto. Recarga de 55 s. Remover a cópia anterior ao ativar.
- **Implementação** — usar modelos locais e variações desenhadas à mão. A piada da IA vem dos erros de desenho. Dispensa API externa, fotos e processamento de imagens. Cópias não reproduzem inventário, poderes, experiência ou saques. Testar saída do dono e do alvo.

### 8. Elimar Gonzalez · `elimar`

- **Balcão do Elimar** — alterna entre três receitas ao agachar e usar G. Exibe a escolha sem gastar ingrediente. Para simular vendas, um aldeão adulto aceita uma bebida por uma esmeralda, com intervalo de um dia de jogo por aldeão. Adiar o comércio se atrapalhar a primeira versão.
- **Shake da Casa (G)** — usa uma garrafa de vidro e uma fruta aceita pela receita. Arremessa a mistura em até seis blocos. Raio de dois blocos, recarga de 8 s. Maçã cura quatro pontos, melancia dá velocidade por 6 s e fruta doce aplica lentidão a inimigos por 3 s. Exibir a receita antes do arremesso.
- **Open Bar (V)** — chuva de bebidas em raio cinco por 8 s. A cada 2 s, uma rodada sorteia uma das três receitas e mostra o ícone antes de cair. Recarga de 60 s. As doses da chuva expiram no impacto e não podem ser vendidas.
- **Teste** — aliado e adversário lado a lado recebem só os efeitos adequados. Inventário cheio, clique repetido ou desconexão não devem duplicar garrafas ou esmeraldas.

### 9. Mister do Sexo · `mister`

O personagem tem certeza de que é especialista em tudo e sempre termina a conversa oferecendo um curso. A graça está na propaganda absurda.

- **Autoridade no Assunto** — ao concluir uma troca com aldeão, ganha um seguidor fictício, até cinco. Intervalo de 30 s por aldeão. Mostrar o contador como se fosse uma live.
- **Aula Grátis (G)** — invoca uma placa por 4 s que atrai mobs hostis comuns em raio cinco. Em PvP, exibe partículas chamativas e lentidão leve de 1 s. Recarga de 12 s. Texto sugerido *Como ficar rico vendendo este mesmo curso.*
- **Arrasta Pra Cima (V)** — ergue inimigos brevemente em raio cinco e gera uma chuva de esmeraldas cenográficas. Cada seguidor gasto dá ao vendedor um ponto de absorção por 8 s. Recarga de 50 s. Funciona sem seguidores, sem o bônus.
- **Escolha de design** — a ideia original incluía roubar esmeraldas. Para evitar treta no servidor, começar com a animação do golpe e preservar o inventário alheio. Se o grupo quiser apostar itens, discutir uma arena opcional. Testar se ninguém recolhe as partículas como itens.

## Regras compartilhadas para multiplayer

- O servidor decide a classe, o alcance, o custo, o dano, o alvo e a recarga. O cliente informa qual botão foi usado. Validar jogador vivo, dimensão, obstáculos, equipe e permissão de PvP antes de aplicar efeitos, inclusive efeitos indiretos de projéteis e invocações.
- Para o protótipo, aliados são o próprio jogador e membros da mesma equipe do placar. Com PvP desligado, trate os demais jogadores como aliados para suporte. Com PvP ligado, jogadores sem equipe podem duelar. Respeite fogo amigo desativado. Pets de aliados ficam protegidos.
- Dano e empurrão em área não atravessam parede sólida. Invisibilidade não concede invulnerabilidade. Teleporte exige destino carregado, dentro da borda do mundo, livre de colisão e sem lava. Explosões e crateras preservam o terreno por padrão.
- Guardar a escolha por UUID no mundo. Ao morrer, sair, trocar de dimensão ou mudar de personagem, remover efeitos temporários, invocações e modificadores próprios. Preservar efeitos de poções, equipamentos e outros mods. Persistir recargas por jogador e habilidade para impedir que reconectar ou trocar de classe zere o relógio.
- Sincronizar estado ao entrar, reaparecer, começar a observar uma entidade e quando algo mudar. Evitar varrer o mundo inteiro a cada tick. Definir limite de invocações por dono. Manter renderização e atalhos no cliente para o servidor dedicado iniciar sem classes gráficas.
- Começar com números centralizados em um lugar. Identificar cada poder por um ID estável e separar exibição em português do estado de jogo. Um personagem novo deve conseguir reutilizar validação, recargas e limpeza.

## Arte e divisão pelo GitHub

Claude implementa mecânicas, integração dos recursos, modelos provisórios, traduções e testes. Codex prepara a arte final em uma etapa própria. O grupo experimenta e decide apelidos e ajustes. Este documento é uma especificação. Os PNGs e o código ainda precisam ser produzidos.

Se a escolha for Java, proposta de raiz para as imagens em `src/main/resources/assets/scaryboys/textures/`. Confirmar com o código antes de desenhar. Usar pixel art com transparência, sem suavização. Ícones de 16×16 para a barra e retratos de 32×32 para uma seleção futura. Combinar cor e silhueta para reconhecer os poderes de relance.

| Personagem | Símbolo | Cores | Efeito que precisa ser legível |
|---|---|---|---|
| Devorador | Bife com marca de mordida | Laranja e vinho | Seis marcas de carga e onda no chão |
| Palito | Três riscos de unha | Ciano e marfim | Garras abertas e retorno à vista |
| Tatame | Nó de faixa | Branco e preto | Janela de interrupção |
| Eclipse | Lua cortada | Violeta e azul | Destino permitido e borda da noite |
| Raquetador | Raquete inclinada | Lima e branco | Janela de rebatida |
| Joelho | Mola com parafuso | Aço e amarelo | Círculo de pouso |
| Prompt | Lápis e cursor | Magenta e turquesa | Contorno de cópia |
| Elimar | Coqueteleira | Coral e verde | Fruta da rodada |
| Mister | Megafone dourado | Dourado e roxo | Alcance da palestra |

**Primeiro pedido de arte para o Codex** — seis ícones de 16×16 em `gui/skill/`, com nomes `fome_de_poder.png`, `barrigada.png`, `rodizio_infinito.png`, `unha_retratil.png`, `de_perfil.png` e `manicure_atrasada.png`. Para as garras equipadas, combinar o modelo e o mapa UV antes da textura. Enquanto isso, usar partículas e texto do jogo. Não referenciar arquivos ausentes.

**Como trabalhar juntos** — manter o guia em `docs/SCARY_BOYS.md`. Sugestões de branches independentes são `feat/sb-base`, `feat/sb-dupla` e `art/sb-dupla`. O responsável pelo código combina caminhos e dimensões com o responsável pela arte antes de integrar. Em cada PR, registrar como testar, o que mudou e quais recursos ainda são provisórios. Anotar no guia as decisões do grupo que substituírem alguma proposta.

## Ordem das entregas

1. **Base** — conferir ambiente, compilar, iniciar cliente e servidor dedicado, criar seleção por comando, estado individual e indicador de recarga. Documentar como rodar o projeto.
2. **Primeira dupla** — entregar Fome de Poder, Barrigada, Unha Retrátil e De Perfil. Testar juntos antes de implementar os dois especiais. Essa é a primeira versão que a turma precisa jogar.
3. **Combate e movimento** — Tatame, Raquetador, Joelho e Eclipse. Testar as interações em dupla, em especial projéteis devolvidos, controle repetido e destinos de teleporte.
4. **Invocações e comércio** — Prompt, Elimar e Mister. Verificar limites, expiração, inventário e economia.
5. **Acabamento** — integrar arte, adicionar seleção visual se o grupo quiser, ajustar áudio, tradução, desempenho e balanceamento com os nove presentes.

## Teste de aceitação da primeira dupla

| Ação | Resultado esperado |
|---|---|
| Comer seis vezes com a barra cheia e tentar uma sétima | Escala máxima de 1,30× em área livre, bônus de 30% e nenhuma carga extra |
| Cancelar a alimentação antes do fim | Nenhuma carga concedida |
| Usar Barrigada com uma carga, depois com duas | Primeiro uso explica a falha. Segundo avança uma vez e desconta duas |
| Ativar Rodízio em túnel baixo | Sem sufocamento, gasto ou recarga |
| Levar ataque de zumbi, flecha de esqueleto e soco de amigo com PvP ativo | Cada acerto válido abre ou renova as garras por 6 s |
| Cair de uma altura ou bloquear totalmente um ataque | Garras permanecem fechadas |
| Ficar invisível e receber Barrigada em campo aberto | Palito reaparece, recebe o empurrão e abre as garras |
| Repetir com PvP desligado | O amigo não causa dano, empurrão ou ativação das garras |
| Observar de outro cliente durante transformação ou invisibilidade | Tamanho, equipamento visível e efeitos correspondem ao estado atual |
| Morrer, reconectar ou trocar enquanto houver efeitos | Sem bônus residual, garras presas ou invisibilidade permanente. Recargas preservadas |

**Claude, comece pela primeira entrega.** Informe o que encontrou no repositório e o que depende de uma escolha da turma. Quando a plataforma estiver definida, implemente em etapas executáveis. Ao finalizar cada uma, informe os arquivos alterados, comandos executados, resultados reais, testes pendentes e o próximo pedido de arte. Diferencie compilação bem-sucedida de uma partida efetivamente testada com duas pessoas.
