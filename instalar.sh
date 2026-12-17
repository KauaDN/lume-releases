#!/bin/bash
# Instalador do Lume para macOS (Apple Silicon).
# Uso: curl -fsSL https://raw.githubusercontent.com/KauaDN/lume-releases/main/instalar.sh | bash
set -euo pipefail

DMG_URL="https://github.com/KauaDN/lume-releases/releases/latest/download/Lume.dmg"
DEST="${LUME_DEST:-/Applications}"

say() { printf '\n\033[1m%s\033[0m\n' "$1"; }

if [ "$(uname -s)" != "Darwin" ]; then echo "O Lume é um app para Mac."; exit 1; fi
if [ "$(uname -m)" != "arm64" ]; then echo "O Lume funciona em Macs com chip Apple (M1 ou mais novo)."; exit 1; fi

# Sem permissão em /Applications: instala na pasta Aplicativos do usuário
if [ ! -w "$DEST" ]; then DEST="$HOME/Applications"; mkdir -p "$DEST"; fi

TMP="$(mktemp -d)"
MNT=""
cleanup() { if [ -n "$MNT" ]; then hdiutil detach -quiet "$MNT" 2>/dev/null || true; fi; rm -rf "$TMP"; }
trap cleanup EXIT

say "Baixando o Lume…"
curl -fL --progress-bar -o "$TMP/Lume.dmg" "$DMG_URL"

say "Instalando em ${DEST}…"
MNT="$(hdiutil attach -nobrowse -readonly -noautoopen "$TMP/Lume.dmg" | awk -F'\t' '/\/Volumes\// {print $NF; exit}')"
[ -d "$MNT/Lume.app" ] || { echo "Não encontrei o app dentro do arquivo baixado."; exit 1; }
# Se uma versão antiga estiver aberta, fecha antes de trocar
if [ -z "${LUME_NO_QUIT:-}" ] && pgrep -x Lume >/dev/null 2>&1; then
  osascript -e 'tell application "Lume" to quit' >/dev/null 2>&1 || true
  sleep 2
fi
rm -rf "$DEST/Lume.app"
ditto "$MNT/Lume.app" "$DEST/Lume.app"
xattr -dr com.apple.quarantine "$DEST/Lume.app" 2>/dev/null || true

# O Lume usa o Claude Code. Se ainda não estiver instalado, instala pelo instalador oficial.
if [ -z "${LUME_SKIP_CLAUDE:-}" ] && ! command -v claude >/dev/null 2>&1 && [ ! -x "$HOME/.local/bin/claude" ]; then
  say "Instalando o Claude Code (o Lume precisa dele)…"
  curl -fsSL https://claude.ai/install.sh | bash || echo "Não deu para instalar o Claude Code agora. O Lume mostra como fazer na primeira tela."
fi

say "Pronto! Abrindo o Lume."
if [ -z "${LUME_NO_OPEN:-}" ]; then open "$DEST/Lume.app"; fi
echo "As próximas versões chegam sozinhas pelo próprio app."
