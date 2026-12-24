# 36 poderes novos do SB-Poderes (Oficina de Poderes)

O PDF "SB-Poderes" tem 6 poderes por personagem. Os 2 marcados **V9** já existiam no jogo (a técnica e o especial de cada um).
Os 4 marcados **IDEIA** entraram agora como **opções** no menu de habilidades da tela de heróis: as **3 técnicas** no [Q] e no [R], o **especial** só no [E].
No menu aparecem com a origem "SB-Poderes". Teste rápido no jogo: F1 → `habs` (lista) e `hab q p1` / `hab e p4` (equipa).

Poderes de **aperte de novo** (Última Fatia, Troca de Sombra, Match Point, Pedido Especial): o 1º toque já conta a recarga; o 2º toque, dentro da janela, faz a segunda parte sem recarga nova.
Puxar, lançar e derrubar valem menos contra chefes e pesados (e eles não são arremessados).

Código: `jogo/scripts/kits/poderes.gd` (lista + o que cada um faz). Id: `p_<personagem>_<nº>` (o 4 é o especial).
Peças novas no motor: guarda com reação (`player.hab_guard_custom`), escudo que reage ao quebrar, monstro preso (`pregar`), cego (`cegar`) e com cupom (`cupom`), iscas `sombra`, `pizza` e `gigante`.

## Devorador

| nº | Poder | Tipo | Recarga | O que faz no jogo |
|---|---|---|---|---|
| p1 | Prato Feito | Técnica [Q/R] | 12 s | Puxa toda comida solta a até 9 m até a boca (cada porção dá suas cargas). Monstros no caminho de cada prato levam 2 de dano e são empurrados pro lado. |
| p2 | Reserva de Gordura | Técnica [Q/R] | 16 s | Gasta 3 cargas: escudo de 12 por 8 s. Se ele quebrar, solta uma onda de impacto em 3,5 m: 5 de dano, empurra longe e deixa tonto 0,6 s. |
| p3 | Pimenta Braba | Técnica [Q/R] | 10 s | Cospe fogo em leque (4,5 m): 5 de dano. Se comeu nos últimos 5 s, deixa uma faixa de brasas por 5 s (1,5 de dano a cada 0,5 s). |
| p4 | Última Fatia | **Especial [E]** | 30 s | Joga uma pizza (até 9 m) que atrai a horda por 4 s. Aperte de novo pra saltar nela: esmaga em 3,5 m com 8 + 2,5 por monstro reunido (máx. 30) e tontura 1 s. |

## Palito Fantasma

| nº | Poder | Tipo | Recarga | O que faz no jogo |
|---|---|---|---|---|
| p1 | Lixa de Bolso | Técnica [Q/R] | 12 s | Fica parado 1 s afiando as unhas. Se terminar sem levar golpe, abre as garras por 3 s (+3 de dano e sangramento). |
| p2 | Fresta | Técnica [Q/R] | 11 s | Vira de lado e atravessa 6 m de fileira sem tomar dano. Com as garras abertas, deixa um corte em cada um (4 de dano e sangramento). |
| p3 | Unha Encravada | Técnica [Q/R] | 12 s | Crava a unha no alvo (até 8 m) e puxa: 4 de dano, ele vem até você e fica tonto 0,6 s. Chefes e pesados: é você que vai até eles. |
| p4 | Mil Cortes de Papel | **Especial [E]** | 30 s | Corre entre os monstros sangrando a até 9 m (até 6) e corta cada um: 6 de dano e sangra de novo. Se só um estiver sangrando, dá 3 cortes nele. |

## Eclipse

| nº | Poder | Tipo | Recarga | O que faz no jogo |
|---|---|---|---|---|
| p1 | Lua Minguante | Técnica [Q/R] | 9 s | Lança uma lua até 8 m que volta à mão: 4 de dano na ida. Na volta, quem ela pegar pelas costas leva 8 (os outros, 3). |
| p2 | Troca de Sombra | Técnica [Q/R] | 14 s | Deixa uma cópia imóvel que atrai os monstros por 5 s (aguenta 20). Aperte de novo pra trocar de lugar com ela. |
| p3 | Prego de Breu | Técnica [Q/R] | 12 s | Prende a sombra de um monstro (até 9 m) por 4 s: 2 de dano, não anda e só gira devagar (só ataca quem estiver na frente dele). |
| p4 | Noite em Dobro | **Especial [E]** | 26 s | Por 6 s, uma sombra aparece atrás de cada monstro que você acertar e repete a lâmina com metade do dano. |

## Joelho de Titânio

| nº | Poder | Tipo | Recarga | O que faz no jogo |
|---|---|---|---|---|
| p1 | Amortecedor | Técnica [Q/R] | 10 s | Trava as joelheiras por 2,5 s: bloqueia o próximo golpe que vier pela frente. Se o golpe vier no primeiro 0,6 s, carrega a mola. |
| p2 | Chute de Tabela | Técnica [Q/R] | 11 s | Chuta o monstro da frente: 6 de dano. Se bater numa parede, fica tonto 2 s. Se bater em outro monstro, derruba os dois (tontos 1,5 s). |
| p3 | Pistão Duplo | Técnica [Q/R] | 8 s | Joelhada curta: 6 de dano. Com a mola carregada, gasta a carga e lança o alvo pro alto com a outra perna (10 de dano, no ar 1,5 s). |
| p4 | Modo Britadeira | **Especial [E]** | 26 s | Finca os pés por 3,2 s e solta 8 joelhadas: cada uma manda uma onda de 6 m pra frente (5 de dano). Gira pra mirar, mas não anda. |

## Prompt Supremo

| nº | Poder | Tipo | Recarga | O que faz no jogo |
|---|---|---|---|---|
| p1 | Ctrl + Z | Técnica [Q/R] | 9 s | Desfaz o seu rascunho mais novo e cega os monstros a até 3 m dele por 3 s (só acham quem está colado). Se o rascunho veio do Faz Eu de Novo, ele volta com metade da recarga. |
| p2 | Borracha Mágica | Técnica [Q/R] | 11 s | Passa uma borracha gigante à frente: apaga os projéteis inimigos até ~5 m e empurra quem estiver perto. Cada projétil apagado deixa o próximo desenho 25% mais forte e 1 s mais longo (até 4). |
| p3 | Copiar e Colar | Técnica [Q/R] | 10 s | Duplica seu rascunho mais novo no ponto mirado. A cópia herda o tempo que falta do original e não pode ser copiada de novo. |
| p4 | Fora da Moldura | **Especial [E]** | 28 s | Desenha um quadro (3 m) no chão por 8 s. Seus desenhos dentro dele ficam gigantes e batem em área (+50%). Se estiver vazio, surge um boneco de papel gigante. |

## Raquetador

| nº | Poder | Tipo | Recarga | O que faz no jogo |
|---|---|---|---|---|
| p1 | Voleio | Técnica [Q/R] | 9 s | Por 2 s, rebate o próximo golpe que vier pela frente. No primeiro 0,6 s, devolve a bola em quem atirou (10 de dano e tonto); depois disso, no monstro da frente (6). |
| p2 | Deixadinha | Técnica [Q/R] | 11 s | Bola curta (até 8 m) que quica e atrai os monstros a até 5,5 m pro ponto de queda. O segundo quique deixa lento por 3 s quem estiver perto. |
| p3 | Efeito Lateral | Técnica [Q/R] | 10 s | Bola curva que contorna o primeiro alvo na mira e bate de lado: 6 de dano nele e em quem estiver perto, empurrando todos pra linha da mira. |
| p4 | Match Point | **Especial [E]** | 28 s | Bola no alvo (7 de dano) que volta depois de cada acerto. Aperte quando ela chegar pra rebater 50% mais forte, até 3 vezes. Errar o tempo encerra a jogada. |

## Mestre do Tatame

| nº | Poder | Tipo | Recarga | O que faz no jogo |
|---|---|---|---|---|
| p1 | Puxada de Guarda | Técnica [Q/R] | 10 s | Puxa o monstro (até 6 m) pra distância de pegada: 2 de dano e tonto 0,6 s. Se for pesado demais, é o Mestre que é puxado. |
| p2 | Defesa de Quadril | Técnica [Q/R] | 12 s | Espera por 1,5 s. Se um monstro te atacar de perto, desvia pras costas dele: ele fica tonto 1 s e o próximo golpe dá +5. |
| p3 | Passagem de Guarda | Técnica [Q/R] | 12 s | Desliza em volta do alvo (até 5 m) até as costas dele, sem tomar dano. Quem cruzar o caminho é varrido (4 de dano, derrubado). |
| p4 | Rei do Tatame | **Especial [E]** | 28 s | Área de luta (4 m) por 8 s. A cada 3 golpes seus lá dentro, todos no círculo caem (4 de dano, tontos 1 s). Usar uma técnica (arremesso) adianta a próxima varrida. |

## Elimar

| nº | Poder | Tipo | Recarga | O que faz no jogo |
|---|---|---|---|---|
| p1 | Pedido Especial | Técnica [Q/R] | 6 s | Escolhe a receita do próximo Shake da Casa (aperte de novo em até 3 s pra passar pra próxima). Sem o Shake equipado, serve meia dose da receita aos seus pés. |
| p2 | Gelo Picado | Técnica [Q/R] | 13 s | Espalha gelo (3,2 m) por 6 s: monstros escorregam pra borda e ficam lentos. Se o Shake Amargo cair no gelo, congela os pés deles (tontos 2,5 s). |
| p3 | Entrega Expressa | Técnica [Q/R] | 12 s | Desliza até o amigo mais perto (até 9 m) e cura os dois em 6. Sozinho, desliza pra mira e bebe a dose (cura 6). |
| p4 | Saideira | **Especial [E]** | 26 s | Serve as três receitas de uma vez (4 m): amigos curam 6 e ganham +30% de velocidade e +15% de dano por 5 s; monstros levam 7, ficam lentos e envenenados. |

## Mister

| nº | Poder | Tipo | Recarga | O que faz no jogo |
|---|---|---|---|---|
| p1 | Cupom de Desconto | Técnica [Q/R] | 10 s | Marca um monstro com "50% OFF" por 8 s (até 10 m). Se o grupo derrubar ele antes, quem derrubou recupera metade da recarga da última técnica. |
| p2 | Microfone Aberto | Técnica [Q/R] | 11 s | Grito em cone (5,5 m): 2 de dano e interrompe golpes (tonto 0,5 s). Cada um interrompido vira seguidor se morrer nos 5,5 s seguintes. |
| p3 | Grupo VIP | Técnica [Q/R] | 14 s | Gasta 2 seguidores: põe o amigo mais perto (até 9 m) na área VIP; os dois andam 30% mais rápido por 6 s. Sozinho, o bônus dura o dobro. |
| p4 | Lançamento ao Vivo | **Especial [E]** | 28 s | Transmissão de 8 s: cada novo seguidor solta uma onda de megafone (7 m, 5 de dano). No público máximo, a próxima onda sai pra todos os lados (6 m). |
