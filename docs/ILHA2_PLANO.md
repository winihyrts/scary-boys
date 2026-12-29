# Ilha 2 — A Ilha do Rascunho (Clone do Prompt Supremo) · plano de trabalho

## Entendi assim
1. **Ilha 2 em 3 atos**, mais difícil que a Ilha 1 (até ~2 h no total), bem detalhada como a Ilha 1.
   - Mais monstros que o Ato 1 da Ilha 1 (que tem ~113 pontos / ~250 monstros de base): meta **~150 pontos / ~360**.
   - **Mais emboscadas**: além das alavancas e pontes, também ao pegar itens de objetivo, abrir portões e falar com moradores.
   - Mais monstros ao mesmo tempo (bandos maiores).
   - **Registros espalhados** pelo mapa inteiro (dentro das casas de cada área, 4 por ato).
2. **Cada monstro com uma mecânica diferente** (nada repetido).
3. **Um guardião no fim de cada ato** (o mais forte do ato); derrotou, abre o próximo ato.
   - Ato 1: **O Curador** · Ato 2: **A Copiadora** · Ato 3: **Clone do Prompt Supremo** (3 fases).
4. **Modelos 3D em blocos** de todos os monstros e guardiões, no mesmo estilo dos nossos.
5. **Som em cada ação de cada monstro**: passo, golpe, especial, dano, morte (arquivos novos; os sons antigos não mudam).
6. **Gráficos mais reais**: céu HDRI, luz e sombras melhores, névoa de volume, oclusão de ambiente (SSAO),
   reflexos, brilho (glow), correção de cor, água e materiais melhores — sem pesar demais.
7. **5 agentes** depois de pronto:
   1. revisa o mapa (texturas, detalhes, o que pode ficar mais bonito);
   2. revisa os monstros (quantidade, dificuldade, habilidades mais desafiadoras);
   3. joga caçando bugs (corrijo na hora);
   4. revisa a modelagem 3D de cada boneco e guardião;
   5. confere se tudo foi aplicado.

## Ordem (checklist — vou marcando)
- [x] 1. Ato 1: mapa detalhado da Vila Desbotada (registros espalhados, mais emboscadas)
- [x] 2. Ato 1: 7 monstros + guardião O Curador (mecânica única de cada um)
- [x] 3. Modelos 3D dos 7 monstros e do Curador
- [x] 4. Sons de cada ação dos monstros (passo, golpe, especial, dano, morte)
- [x] 5. Gráficos mais reais (céu HDRI, luz, sombras, névoa, brilho, cor) — sem SSAO (o modo de vídeo do jogo não tem); usei céu procedural, névoa baixa, brilho, cor, sombra de quina e água com reflexo
- [x] 6. Agentes 1–4: mapa · monstros/dificuldade · caça de bugs (corrijo na hora) · modelagem 3D
- [x] 7. Agente 5: confere se tudo foi aplicado → **publicar o Ato 1 pra você testar**
- [ ] 8. Ato 2: Fábrica de Cópias + 7 monstros + guardiã A Copiadora
- [ ] 9. Ato 3: Museu do Supremo + 7 monstros + Clone do Prompt Supremo (3 fases)
- [ ] 10. Agentes de novo na ilha inteira → publicar a Ilha 2 completa

## Monstros do Ato 1 (cada um com uma mecânica)
| Monstro | Mecânica única |
|---|---|
| Rascunho | Vem em bando grande; **rolar através dele apaga ele na hora** |
| Borracha Rolante | Rola em linha reta; quem é atingido **perde escudo e buffs** |
| Pincel Seco | Deixa um **rastro de tinta cinza que deixa lento** |
| Moldura Vazia | Finge ser quadro na parede; **prende quem passa** por 2 s |
| Respingo | **Pula** em cima do herói e deixa uma **poça que machuca** |
| Cópia Torta | **Copia o seu golpe**: o próximo ataque dele devolve o dano que levou |
| Apontador | Gira, **perfura em linha longa** com aviso e fica **tonto** depois (hora de bater) |
| **O Curador** (guardião) | Emoldura heróis, chama Molduras e Cópias, **restaura a vida** pintando (interrompível) |

## Dicas do que dá pra acrescentar (você escolhe)
- **A cor volta**: cada área liberada ganha cor de novo (o mapa começa cinza).
- **Galeria de troféus**: cada registro achado vira um quadro no Santuário.
- **Pincel lendário**: item único do Curador (deixa rastro de tinta que deixa os monstros lentos).
- **Modo "Restaurar a obra"**: puzzle opcional de montar um quadro rasgado em cada ato (baú raro).
- **Clima**: chuva de tinta em algumas áreas (poças coloridas no chão).
- **Moradores que voltam**: depois de libertos, aparecem pintados na vila e vendem/dão itens.
