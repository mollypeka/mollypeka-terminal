#!/usr/bin/env bash
# Instalador do MollyPeka Terminal (rodar dentro do Termux)
set -e
ORIGEM="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
SILENCIOSO=0; [[ "${1:-}" == "--silencioso" ]] && SILENCIOSO=1
source "$ORIGEM/lib/ui.sh"

BASE="${PREFIX:-$HOME/.local}"
DEST="$BASE/share/mollypeka-terminal"
BIN="$BASE/bin"
MPT_HOME="$HOME/.mpt"

[[ $SILENCIOSO -eq 0 ]] && gato
[[ "${PREFIX:-}" == *com.termux* ]] || aviso "Não parece ser o Termux. Vou instalar mesmo assim em $BASE."

if [[ $SILENCIOSO -eq 0 ]] && command -v pkg >/dev/null 2>&1; then
  info "Instalando o básico (git, curl, jq)..."
  pkg update -y && pkg install -y git curl jq
fi

info "Copiando arquivos..."
mkdir -p "$DEST" "$BIN" "$MPT_HOME/ext"
if [[ "$ORIGEM" != "$DEST" ]]; then
  rm -rf "${DEST:?}"/*
  cp -r "$ORIGEM"/bin "$ORIGEM"/lib "$ORIGEM"/comandos "$ORIGEM"/tema "$ORIGEM"/extensoes "$ORIGEM"/VERSION "$ORIGEM"/CHANGELOG.md "$DEST"/
fi
chmod +x "$DEST/bin/mpt"
ln -sf "$DEST/bin/mpt" "$BIN/mpt"

# Lembra de onde veio (para "mpt atualizar" quando instalado via git)
source "$DEST/lib/config.sh"
cfg_set origem "$ORIGEM"

info "Aplicando visual..."
mkdir -p "$HOME/.termux"
for f in colors.properties termux.properties; do
  if [[ -f "$HOME/.termux/$f" && ! -f "$HOME/.termux/$f.antes-mpt" ]]; then
    cp "$HOME/.termux/$f" "$HOME/.termux/$f.antes-mpt"
  fi
done
TEMA="$(cfg_get tema 2>/dev/null || true)"; TEMA="${TEMA:-mollypeka}"
cp "$DEST/tema/$TEMA.cores" "$HOME/.termux/colors.properties"
cp "$DEST/tema/termux.properties" "$HOME/.termux/termux.properties"
touch "$HOME/.hushlogin"   # esconde a mensagem padrão do Termux

RC="$HOME/.bashrc"
touch "$RC"
if ! grep -q '>>> mollypeka-terminal >>>' "$RC"; then
  cat >> "$RC" <<EOF

# >>> mollypeka-terminal >>>
[ -f "$DEST/lib/shell.sh" ] && source "$DEST/lib/shell.sh"
# <<< mollypeka-terminal <<<
EOF
fi
command -v termux-reload-settings >/dev/null 2>&1 && termux-reload-settings || true

ok "MollyPeka Terminal instalado!"
if [[ $SILENCIOSO -eq 0 ]]; then
  echo
  info "Feche e abra o Termux (ou digite ${ROSA}exec bash${R}) para ver o visual novo."
  info "Para ligar o Claude: ${ROSA}mpt chave${R}"
  info "Para ver tudo:       ${ROSA}mpt ajuda${R}"
fi
