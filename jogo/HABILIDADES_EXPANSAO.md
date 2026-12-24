# 90 habilidades da expansão (v13)

Todas as 90 habilidades do PDF "Expansão 90 Habilidades" estão no jogo como **opções** no menu de habilidades da tela de heróis.
Cada personagem ganhou as suas 10: as **7 técnicas** aparecem no [Q] e no [R], as **3 especiais** só no [E] (no máximo 1 especial equipada, como manda o PDF).
Dá pra testar rápido no jogo: F1 → digite `habs` (lista) e `hab q 3` / `hab e 9` (equipa).

Regras: técnicas com a recarga do PDF; especiais 25% mais curtas que no PDF. Puxar, lançar, agarrar e derrubar valem menos contra chefes (e chefes não são arremessados).

Código: `jogo/scripts/kits/expansao.gd` (lista + o que cada uma faz). Id de cada uma: `x_<personagem>_<nº>`.

## Devorador

| nº | Habilidade | Tipo | Recarga | O que faz no jogo |
|---|---|---|---|---|
| 1 | Engole-Projéteis | Técnica [Q/R] | 14 s | Por 3 s, o próximo golpe que viria em você é engolido: dano zero e +1 carga de comida. |
| 2 | Língua Chicote | Técnica [Q/R] | 13 s | Língua em linha reta até 5 m: 4 de dano e deixa tonto 0,8 s (cancela golpes sendo preparados). |
| 3 | Refluxo Ácido | Técnica [Q/R] | 17 s | Jato de ácido em cone (4,5 m): 5 de dano e corrói a armadura (vulnerável: +30% de dano por 5 s). |
| 4 | Deslize Gorduroso | Técnica [Q/R] | 16 s | Desliza 7 m sem tomar dano; quem estiver no caminho escorrega (tonto 0,6 s, lento 1,5 s). |
| 5 | Cotovelada Brutal | Técnica [Q/R] | 12 s | Avança um passo e acerta o monstro mais perto (2,5 m): 12 de dano e tontura 0,8 s. |
| 6 | Estômago de Pedra | Técnica [Q/R] | 21 s | Por 5 s fica firme: não é empurrado, puxado nem fica lento (tira a lentidão que já tinha). |
| 7 | Calorias Compartilhadas | Técnica [Q/R] | 20 s | Gasta 2 cargas: você e os amigos a até 6 m andam +25% e batem 25% mais rápido por 6 s. |
| 8 | Catapulta de Inimigo | **Especial [E]** | 26 s | Agarra o monstro mais perto e arremessa 7 m na mira: 6 de dano nele e 6 em quem estiver onde ele cair. Grandes só levam 8 e ficam tontos. |
| 9 | Metabolismo Frenético | **Especial [E]** | 29 s | Gasta 4 cargas: por 8 s bate 40% mais rápido e todo 3º golpe solta um impacto de 4 em volta do alvo. |
| 10 | Devolução Calórica | **Especial [E]** | 32 s | Por 4 s guarda 30% do dano que levar (e leva 30% menos). No fim explode em 4 m: 4 + 1,5x o guardado (máx. 30). |

## Palito

| nº | Habilidade | Tipo | Recarga | O que faz no jogo |
|---|---|---|---|---|
| 1 | Corte de Tendão | Técnica [Q/R] | 13 s | Corte baixo no monstro mais perto (3 m): 3 de dano e lento por 4 s. |
| 2 | Ponto Cego | Técnica [Q/R] | 15 s | Passo veloz pras costas do monstro mais perto. O próximo golpe (até 3 s) dá +6 e deixa tonto. |
| 3 | Finta de Ombro | Técnica [Q/R] | 14 s | Por 2,5 s, o próximo golpe em você erra e o atacante leva o contra-ataque: 6 de dano e tonto 1,5 s. |
| 4 | Risco de Saída | Técnica [Q/R] | 17 s | Risca o chão e pula 4 m pra trás. O 1º monstro que passar no risco: 5 de dano, sangra e fica tonto. |
| 5 | Desarme Reflexo | Técnica [Q/R] | 12 s | Rebate quem estiver a até 2,5 m: cancela o golpe (tonto 1 s) e eles batem 35% mais fraco por 4 s. |
| 6 | Passo de Parede | Técnica [Q/R] | 18 s | Ricocheteia 6 m pro lado sem tomar dano. O próximo golpe (até 3 s) dá +5. |
| 7 | Marca de Hemorragia | Técnica [Q/R] | 16 s | Marca o monstro mais perto (4 m): sangra e fica vulnerável (+30% de dano) por 5 s. |
| 8 | Instinto Inalcançável | **Especial [E]** | 27 s | Por 6 s, os 3 primeiros golpes em você são desviados sozinhos, cada um com um corte de volta (4 + sangra). |
| 9 | Silêncio Cirúrgico | **Especial [E]** | 26 s | Avança até um monstro a até 7 m: 6 de dano, tonto 2,5 s (cancela o que ele preparava) e fraco por 4 s. |
| 10 | Caçada Encadeada | **Especial [E]** | 30 s | Marca até 3 monstros (vulneráveis por 8 s). Cada marcado que morrer deixa seu próximo golpe com +8. |

## Eclipse

| nº | Habilidade | Tipo | Recarga | O que faz no jogo |
|---|---|---|---|---|
| 1 | Visão do Ocaso | Técnica [Q/R] | 14 s | Revela monstros escondidos a até 12 m (Mímicos aparecem) e todos ficam vulneráveis por 3 s. |
| 2 | Cortina de Crepúsculo | Técnica [Q/R] | 18 s | Parede de sombra na mira (até 6 m) por 5 s: some com todo disparo de monstro que entrar nela. |
| 3 | Vínculo Umbral | Técnica [Q/R] | 17 s | Liga os 2 monstros mais perto da mira por 6 s: 40% do dano em um repete no outro. |
| 4 | Rastro Noturno | Técnica [Q/R] | 16 s | Desliza 6 m. No fim, você e os amigos a até 4 m ficam +30% rápidos por 4 s e perdem a lentidão. |
| 5 | Fenda Silenciosa | Técnica [Q/R] | 13 s | Corte de sombra em linha (9 m): 3 de dano, tonto 0,9 s (cancela preparos) e fraco por 3 s. |
| 6 | Orbe Vigia | Técnica [Q/R] | 20 s | Um olho de sombra te protege por 7 s: segura o primeiro golpe ou disparo que viria em você. |
| 7 | Selo de Penumbra | Técnica [Q/R] | 18 s | Selo no chão (até 9 m, dura 10 s). O 1º monstro que entrar é revelado, fica vulnerável 5 s e lento. |
| 8 | Constelação Morta | **Especial [E]** | 29 s | 4 sinais ligados na mira (dura 6 s): quem estiver dentro leva 2 por 0,5 s, é revelado e fica vulnerável. |
| 9 | Coroa Sem Luz | **Especial [E]** | 27 s | Por 6 s, uma auréola absorve até 3 golpes ou disparos. No fim, atira 6 de dano por golpe absorvido no mais perto. |
| 10 | Maré da Meia-Noite | **Especial [E]** | 32 s | Onda larga de sombra (12 m de corredor): 8 de dano, joga os monstros pra longe e deixa tontos. |

## Joelho

| nº | Habilidade | Tipo | Recarga | O que faz no jogo |
|---|---|---|---|---|
| 1 | Giro de Calcanhar | Técnica [Q/R] | 14 s | Chute giratório: 5 de dano em tudo a até 2,8 m e empurra pra longe. |
| 2 | Quicada de Parede | Técnica [Q/R] | 16 s | Impulso de 8 m na direção da mira, sem tomar dano no caminho. |
| 3 | Desvio de Baixa Altura | Técnica [Q/R] | 13 s | Desliza 5 m por baixo dos golpes. O próximo golpe (até 3 s) alcança +1,5 m e deixa tonto. |
| 4 | Carga de Pistão | Técnica [Q/R] | 15 s | Comprime as molas: o próximo golpe (até 4 s) dá +9 e empurra muito. |
| 5 | Pêndulo de Perna | Técnica [Q/R] | 15 s | Chute em meia-lua (3,2 m à frente): 5 de dano e tontura 1 s. |
| 6 | Trava de Movimento | Técnica [Q/R] | 18 s | Marca cinética em volta (3 m, 6 s): monstros dentro ficam lentos e não conseguem investir. |
| 7 | Piso de Pressão | Técnica [Q/R] | 17 s | Placa no chão (até 6 m, 10 s). O 1º monstro que pisar voa pra cima (1,2 s) e leva 4. |
| 8 | Circuito de Ricochete | **Especial [E]** | 29 s | Ricocheteia entre até 4 monstros a até 10 m: joelhada de 7 em cada um (tonto 0,4 s). |
| 9 | Pogo de Titânio | **Especial [E]** | 30 s | 3 pulos seguidos onde você está, sem tomar dano: anéis de 2,5 / 3 / 3,5 m com 5 / 7 / 9 de dano. |
| 10 | Mola em Cadeia | **Especial [E]** | 32 s | 3 molas em linha na mira (8 s). Monstro que pisar numa é jogado na próxima; a última lança pro alto (6 de dano). |

## Prompt

| nº | Habilidade | Tipo | Recarga | O que faz no jogo |
|---|---|---|---|---|
| 1 | Sublinhado Crítico | Técnica [Q/R] | 14 s | Sublinha o monstro mais perto da mira (8 m): vulnerável por 6 s (todo mundo bate +30% nele). |
| 2 | Paleta Mutável | Técnica [Q/R] | 20 s | Pinta 3 m na mira por 6 s. A cor troca a cada uso: vermelha +25% de dano, azul -30% de dano recebido, amarela +30% de velocidade. |
| 3 | Régua de Perspectiva | Técnica [Q/R] | 18 s | Traça uma parede translúcida de 5 m na frente (5 s) que some com os disparos dos monstros. |
| 4 | Hachura de Atraso | Técnica [Q/R] | 16 s | Hachura de 3 m na mira por 6 s: monstros dentro ficam lentos e batem 35% mais fraco. |
| 5 | Pincel de Tração | Técnica [Q/R] | 15 s | Pincelada larga (7 m) que arrasta os monstros na direção da mira: 2 de dano e tontura curta. |
| 6 | Legenda de Fraqueza | Técnica [Q/R] | 17 s | Legenda no monstro mais perto da mira (9 m): o próximo efeito que ele levar (lento, tonto, veneno, sangra) dura o dobro. |
| 7 | Rascunho de Plataforma | Técnica [Q/R] | 19 s | Desenha degraus e salta por eles: 8 m sem tomar dano, e o próximo golpe (até 3 s) dá +4. |
| 8 | Quadro Sequencial | **Especial [E]** | 29 s | 3 painéis em linha na mira (4 s): o 1º deixa lento, o 2º levanta os monstros e o 3º explode em tinta (8 de dano). |
| 9 | Revisão Final | **Especial [E]** | 30 s | Marca 3,5 m na mira por 6 s. No fim, cada monstro marcado leva de novo metade do dano que levou (máx. 25; chefe 12). |
| 10 | Cenário Dobrado | **Especial [E]** | 32 s | Dobra o cenário na mira: puxa os monstros a até 5 m pro centro (vulneráveis 4 s) e a dobra explode (6 de dano). |

## Raquetador

| nº | Habilidade | Tipo | Recarga | O que faz no jogo |
|---|---|---|---|---|
| 1 | Lob de Fundo | Técnica [Q/R] | 14 s | Bola em arco alto até 11 m, por cima da primeira fila: 7 de dano em 2,2 m. |
| 2 | Smash Descendente | Técnica [Q/R] | 16 s | Salta até 6 m na mira e esmaga: 11 de dano em 1,8 m e tontura 1 s. |
| 3 | Bola Prensada | Técnica [Q/R] | 17 s | Gruda a bola no monstro mais perto da mira (8 m). Se você acertar ele de novo em 5 s, explode: 8 em 2,2 m. Senão, 2. |
| 4 | Rede de Bloqueio | Técnica [Q/R] | 19 s | Rede de energia de 5 m à frente por 4 s: some com os disparos dos monstros. |
| 5 | Quicar de Parede | Técnica [Q/R] | 15 s | Bola de efeito que contorna a parede: acerta o monstro mais perto (12 m) mesmo atrás de obstáculo, 8 de dano. |
| 6 | Bola de Efeito Morto | Técnica [Q/R] | 13 s | A bola para no chão (até 9 m, 8 s). O 1º monstro que chegar perto: 3 de dano, tonto 1,2 s e vulnerável. |
| 7 | Troca de Quadra | Técnica [Q/R] | 16 s | Desliza 5 m pro lado. O próximo golpe (até 3 s) dá +6. |
| 8 | Tiebreak de Alvos | **Especial [E]** | 29 s | Bola ricocheteia em até 4 monstros a até 12 m: 5, 7, 9 e 11 de dano. |
| 9 | Quadra Elástica | **Especial [E]** | 30 s | Quadra elástica de 3,5 m na mira por 7 s: monstros dentro são lançados pro alto o tempo todo. |
| 10 | Saque de Sete Efeitos | **Especial [E]** | 32 s | Saque em zigue-zague na mira: 3 impactos de 6, 6 e 8; o último deixa tonto e empurra. |

## Tatame

| nº | Habilidade | Tipo | Recarga | O que faz no jogo |
|---|---|---|---|---|
| 1 | Chave de Braço | Técnica [Q/R] | 15 s | Prende o braço do monstro mais perto (2,5 m): 3 de dano, tonto 1 s e fraco por 5 s. |
| 2 | Raspagem de Tornozelo | Técnica [Q/R] | 13 s | Rasteira no monstro da frente (2,5 m): 4 de dano e cai (tonto 1,5 s). |
| 3 | Rolamento de Fuga | Técnica [Q/R] | 14 s | Rola por baixo e termina atrás do monstro mais perto, sem tomar golpe no caminho. |
| 4 | Base Irremovível | Técnica [Q/R] | 18 s | Postura firme por 3 s: não é empurrado nem puxado e leva 40% menos dano. |
| 5 | Trava de Ombro | Técnica [Q/R] | 16 s | Trava o ombro do monstro mais perto (2,5 m): 3 de dano, fraco 4 s e lento 3 s. |
| 6 | Laço de Pernas | Técnica [Q/R] | 17 s | Prende as pernas do monstro mais perto (2,5 m): fica lento 4 s e tonto 0,5 s. |
| 7 | Chave de Pulso | Técnica [Q/R] | 12 s | Desvia o pulso de quem estiver a até 2,5 m na frente: cancela o golpe (tonto 1,2 s) e 2 de dano. |
| 8 | Domínio de Solo | **Especial [E]** | 29 s | Zona de luta de 3,5 m em volta por 4 s: os monstros dentro caem toda hora (chefe só fica mais lento). |
| 9 | Cadeia de Pegadas | **Especial [E]** | 30 s | Pega até 3 monstros a até 8 m, um por vez (6 de dano e tonto) e larga todos juntos na sua frente. |
| 10 | Contra-ataque de Faixa | **Especial [E]** | 32 s | Postura de leitura por 6 s: o primeiro golpe em você é desviado e o atacante cai (6 de dano, tonto 1,5 s). |

## Elimar

| nº | Habilidade | Tipo | Recarga | O que faz no jogo |
|---|---|---|---|---|
| 1 | Cítrico Purificante | Técnica [Q/R] | 16 s | Névoa cítrica: você e os amigos a até 5 m perdem veneno e lentidão; monstros no cone levam 3 e perdem bônus. |
| 2 | Espuma de Choque | Técnica [Q/R] | 14 s | Onda de espuma em cone (4 m): empurra longe, 2 de dano e cancela golpes (tonto 0,6 s). |
| 3 | Bolha Fermentada | Técnica [Q/R] | 18 s | Prende o monstro mais perto da mira (8 m) numa bolha por 1,5 s; ao estourar, 4 de dano. |
| 4 | Xarope Viscoso | Técnica [Q/R] | 17 s | Faixa de xarope de 6 m na mira por 6 s: monstros que passam ficam lentos. |
| 5 | Brinde Sincronizado | Técnica [Q/R] | 20 s | Por 6 s, cada golpe seu dá aos amigos a até 8 m +20% de velocidade de ataque (2 s). |
| 6 | Espuma Antichama | Técnica [Q/R] | 19 s | Espuma em você e nos amigos a até 5 m: tira veneno e lentidão e dá -25% de dano recebido por 6 s. |
| 7 | Dosagem Perfeita | Técnica [Q/R] | 18 s | Corta pela metade a recarga das suas outras habilidades normais ([Q]/[R]). |
| 8 | Cascata de Espuma | **Especial [E]** | 29 s | Onda de espuma larga (8 m): 4 de dano, empurra e cancela golpes; você e os amigos perdem lentidão. |
| 9 | Fermentação Selvagem | **Especial [E]** | 30 s | 5 focos borbulhantes na mira (8 s). Monstro que pisar estoura o foco (5 de dano, lento) e outro foco estoura junto. |
| 10 | Coquetel de Contraste | **Especial [E]** | 32 s | Alterna a cada uso. Clara: amigos a até 6 m +25% de dano e +20% de velocidade por 6 s. Amarga: monstros a até 6 m fracos 6 s, lentos e 3 de dano. |

## Mister

| nº | Habilidade | Tipo | Recarga | O que faz no jogo |
|---|---|---|---|---|
| 1 | Algoritmo Favorável | Técnica [Q/R] | 15 s | Por 6 s, acertar 3 monstros diferentes dá +1 seguidor e +8 no próximo golpe. |
| 2 | Nota da Comunidade | Técnica [Q/R] | 17 s | Nota no monstro mais perto da mira (10 m): perde os bônus, é revelado e fica vulnerável 3 s. |
| 3 | Enquete Relâmpago | Técnica [Q/R] | 18 s | Alterna a cada uso, zona de 3 m na mira por 6 s. Azul: monstros dentro batem mais fraco. Dourada: amigos dentro +30% rápidos. |
| 4 | Pacto de Bastidores | Técnica [Q/R] | 20 s | Por 6 s, o próximo golpe em você vem pela metade, e os amigos a até 6 m levam 30% menos dano. |
| 5 | Comentário Fixado | Técnica [Q/R] | 14 s | Fixa um comentário no atirador mais perto (12 m): erra mais (fraco 6 s), é revelado e fica vulnerável 3 s. |
| 6 | Selo Verificado | Técnica [Q/R] | 19 s | Você fica firme por 5 s; você e os amigos a até 6 m perdem veneno e lentidão e levam 15% menos dano. |
| 7 | Trendsetter | Técnica [Q/R] | 16 s | Trilha de 8 m na mira: os monstros nela são empurrados na direção marcada e ficam lentos. |
| 8 | Cancelamento Público | **Especial [E]** | 29 s | Onda de reprovação em cone (6 m): 4 de dano, perdem bônus e batem 35% mais fraco por 6 s. |
| 9 | Feed Descontrolado | **Especial [E]** | 30 s | Faixa de posts desliza 10 m pela mira por 6 s, empurrando os monstros pro lado (1 de dano por toque). |
| 10 | Contrato Premium | **Especial [E]** | 32 s | Por 8 s, cada monstro derrubado dá a você e aos amigos a até 8 m um escudo que cresce (+3, até 12). |
