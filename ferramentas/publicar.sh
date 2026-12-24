#!/usr/bin/env bash
# Publica uma versão nova do Scary Boys no GitHub (o botão "Atualizar" do jogo acha ela sozinho).
# Uso, a partir da pasta do repositório:  ferramentas/publicar.sh "o que mudou"
# Antes: aumente VERSAO em jogo/scripts/atualizador.gd (ex.: 14 → 15) e salve o código no GitHub.
set -euo pipefail
cd "$(dirname "$0")/.."
VERSAO=$(grep -m1 '^const VERSAO' jogo/scripts/atualizador.gd | sed -E 's/.*"(.*)".*/\1/')
TAG="v$VERSAO"
NOTAS="${1:-Versão $TAG}"
echo "Exportando $TAG…"
mkdir -p build
(cd jogo && godot --headless --export-release "Windows Desktop" ../build/ScaryBoys.exe)
PASTA="build/ScaryBoys_$TAG"
rm -rf "${PASTA:?}" "build/ScaryBoys_$TAG.zip"
mkdir -p "$PASTA"
cp build/ScaryBoys.exe "$PASTA/"
cp jogo/README.md "$PASTA/LEIA-ME.md"
(cd build && zip -q -r -9 "ScaryBoys_$TAG.zip" "ScaryBoys_$TAG")
echo "Criando a versão $TAG no GitHub…"
gh release create "$TAG" "build/ScaryBoys_$TAG.zip" --repo winihyrts/scary-boys --title "Scary Boys $TAG" --notes "$NOTAS"
echo "Pronto: quem abrir o jogo vai ver o botão Atualizar para $TAG."
