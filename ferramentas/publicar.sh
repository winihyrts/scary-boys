#!/usr/bin/env bash
# Publica uma versão nova do Scary Boys no GitHub (o botão "Atualizar" do jogo acha ela sozinho).
# Uso, a partir da pasta do repositório:  ferramentas/publicar.sh "o que mudou"
# Antes: aumente VERSAO em jogo/scripts/atualizador.gd (ex.: 14 → 15).
#
# O que ele faz:
#  1. exporta o jogo e faz o ScaryBoys_vXX.zip;
#  2. põe o zip na branch "downloads" (só a versão mais nova fica lá, pra o repositório não crescer);
#  3. atualiza atualizacao.json na main, que é o que o jogo lê pra saber se tem versão nova.
set -euo pipefail
cd "$(dirname "$0")/.."
RAIZ=$(pwd)
REPO=winihyrts/scary-boys
VERSAO=$(grep -m1 '^const VERSAO' jogo/scripts/atualizador.gd | sed -E 's/.*"(.*)".*/\1/')
TAG="v$VERSAO"
NOTAS="${1:-Versão $TAG}"
ZIP="ScaryBoys_$TAG.zip"

echo "1/3 Exportando $TAG…"
mkdir -p build
(cd jogo && godot --headless --export-release "Windows Desktop" ../build/ScaryBoys.exe)
rm -rf "build/ScaryBoys_$TAG" "build/$ZIP"
mkdir -p "build/ScaryBoys_$TAG"
cp build/ScaryBoys.exe "build/ScaryBoys_$TAG/"
cp jogo/README.md "build/ScaryBoys_$TAG/LEIA-ME.md"
cp ATUALIZACOES.md "build/ScaryBoys_$TAG/"
(cd build && zip -q -r -9 "$ZIP" "ScaryBoys_$TAG")
TAMANHO=$(stat -c %s "build/$ZIP")

echo "2/3 Enviando o zip para a branch downloads…"
TMP=$(mktemp -d)
cp "build/$ZIP" "$TMP/"
cat > "$TMP/README.md" <<TXT
# Scary Boys — download

Versão mais nova: **$TAG** → [$ZIP]($ZIP?raw=true)

Descompacte numa pasta comum e abra o ScaryBoys.exe. Depois o jogo se atualiza sozinho (botão Atualizar na tela de título).
TXT
(
	cd "$TMP"
	git init -q -b downloads
	git add -A
	git -c user.name="$(git -C "$RAIZ" log -1 --format=%an)" -c user.email="$(git -C "$RAIZ" log -1 --format=%ae)" commit -q -m "Scary Boys $TAG"
	git push -q --force "$(git -C "$RAIZ" remote get-url origin)" downloads:downloads
)
rm -rf "${TMP:?}"

echo "3/3 Atualizando atualizacao.json na main…"
python3 - "$TAG" "$REPO" "$ZIP" "$TAMANHO" "$NOTAS" <<'PY'
import json, sys
tag, repo, zipname, size, notas = sys.argv[1:]
json.dump({"versao": tag.lstrip("v"), "url": f"https://raw.githubusercontent.com/{repo}/downloads/{zipname}",
           "tamanho": int(size), "notas": notas}, open("atualizacao.json", "w"), ensure_ascii=False, indent=2)
PY
git add atualizacao.json
git commit -q -m "Publica $TAG" || true
git push -q origin main
echo "Pronto: quem abrir o jogo vai ver o botão Atualizar para $TAG."
