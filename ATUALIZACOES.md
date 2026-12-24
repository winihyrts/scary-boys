# Como as atualizações funcionam

O jogo se atualiza sozinho pelo GitHub, sem desinstalar nada.

## Para quem joga
1. Abra o jogo. No canto de baixo da tela de título aparece a versão (ex.: **Versão v14**).
2. Se saiu uma versão nova, aparece o botão laranja **"Atualizar para v15"**.
3. Clique: o jogo baixa a versão nova (~45 MB), fecha, troca o `ScaryBoys.exe` e abre de novo sozinho.
4. O progresso (níveis, itens, capítulos) fica salvo: ele mora na pasta do usuário, não junto do jogo.

Dicas:
- Deixe o jogo numa pasta comum (Área de Trabalho, Documentos, Downloads). Em "Arquivos de Programas" o Windows não deixa trocar o arquivo; aí o jogo abre a página de download para baixar na mão.
- Sem internet, o jogo funciona normal; só não aparece o botão.
- **Só uma vez:** quem ainda tem a v13 ou mais antiga precisa baixar a v14 na mão (ela é a primeira com o botão):
  https://github.com/winihyrts/scary-boys/tree/downloads

## Para publicar uma versão nova
1. Aumente `VERSAO` em `jogo/scripts/atualizador.gd` (ex.: `"14"` → `"15"`).
2. Salve o código no GitHub (commit + push na `main`).
3. Rode `ferramentas/publicar.sh "o que mudou"`. Ele exporta o jogo, faz o zip, põe o zip na branch
   `downloads` (só a versão mais nova fica lá) e atualiza o `atualizacao.json` na `main`.

Como funciona por dentro: o jogo lê `atualizacao.json` da `main` (versão mais nova + endereço do zip),
compara o número da versão com o dele e baixa o `.zip`. Um pequeno `.bat` espera o jogo fechar,
troca o `.exe` e abre de novo. Se um dia vocês preferirem publicar em **Releases** do GitHub (anexando o
`ScaryBoys_vXX.zip`), o jogo também entende: ele tenta o `atualizacao.json` primeiro e, se não achar, a última versão em Releases.
