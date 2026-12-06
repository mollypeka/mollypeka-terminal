#!/usr/bin/env bash
# Instalador do MollyPeka Terminal
# Funciona no Android (Termux), Linux, Mac, Windows (Git Bash) e WSL.
set -e
ORIGEM="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
SILENCIOSO=0; [[ "${1:-}" == "--silencioso" ]] && SILENCIOSO=1

# O MollyPeka precisa do Bash 4 ou mais novo (o Mac vem com o 3.2)
if (( BASH_VERSINFO[0] < 4 )); then
  echo "O MollyPeka precisa do Bash 4+. No Mac: brew install bash  e rode este instalador de novo."
  exit 1
fi

source "$ORIGEM/lib/ui.sh"
MPT_HOME="$HOME/.mpt"
source "$ORIGEM/lib/config.sh"
source "$ORIGEM/lib/sistema.sh"
source "$ORIGEM/lib/i18n.sh"
source "$ORIGEM/lib/pacotes.sh"

BASE="$MPT_BASE"
DEST="$BASE/share/mollypeka-terminal"
BIN="$BASE/bin"

[[ $SILENCIOSO -eq 0 ]] && gato
info "$(t "Sistema: %s" "$(mpt_nome_so)")"

if [[ $SILENCIOSO -eq 0 ]]; then
  info "Instalando o básico (git, curl, jq)..."
  if [[ "$MPT_SO" == android ]]; then
    pkg update -y && pkg install -y git curl jq
  else
    falta=(); for p in git curl jq; do tem "$p" || falta+=("$p"); done
    if (( ${#falta[@]} )); then
      [[ "$(mpt_gerenciador)" == apt-get ]] && _sudo apt-get update -qq
      pkg_instalar "${falta[@]}" || aviso "$(t "Instale manualmente: %s" "${falta[*]}")"
    fi
  fi
fi

info "Copiando arquivos..."
mkdir -p "$DEST" "$BIN" "$MPT_HOME/ext"
if [[ "$ORIGEM" != "$DEST" ]]; then
  rm -rf "${DEST:?}"/*
  cp -r "$ORIGEM"/bin "$ORIGEM"/lib "$ORIGEM"/comandos "$ORIGEM"/tema "$ORIGEM"/extensoes "$ORIGEM"/idiomas "$ORIGEM"/arte "$ORIGEM"/VERSION "$ORIGEM"/CHANGELOG.md "$DEST"/
fi
chmod +x "$DEST/bin/mpt"
if [[ "$MPT_SO" == windows ]]; then
  # no Git Bash os links simbólicos nem sempre funcionam: cria um lançador
  printf '#!/usr/bin/env bash\nexec bash "%s/bin/mpt" "$@"\n' "$DEST" > "$BIN/mpt"; chmod +x "$BIN/mpt"
else
  ln -sf "$DEST/bin/mpt" "$BIN/mpt"
fi

# Lembra de onde veio (para "mpt atualizar")
cfg_set origem "$ORIGEM"

# Visual: no Termux muda as cores do terminal; nos outros, o prompt e a tela de abertura
if [[ "$MPT_SO" == android ]]; then
  info "Aplicando visual..."
  mkdir -p "$HOME/.termux"
  for f in colors.properties termux.properties; do
    if [[ -f "$HOME/.termux/$f" && ! -f "$HOME/.termux/$f.antes-mpt" ]]; then
      cp "$HOME/.termux/$f" "$HOME/.termux/$f.antes-mpt"
    fi
  done
  TEMA="$(cfg_get tema 2>/dev/null || true)"; TEMA="${TEMA:-mollypeka}"
  cp "$DEST/tema/$TEMA.cores" "$HOME/.termux/colors.properties"
  # mantém configurações que outros apps precisam (ex.: app da Molly)
  externo="$(grep -h '^[[:space:]]*allow-external-apps' "$HOME/.termux/termux.properties" 2>/dev/null || true)"
  cp "$DEST/tema/termux.properties" "$HOME/.termux/termux.properties"
  [[ -n "$externo" ]] && printf '\n%s\n' "$externo" >> "$HOME/.termux/termux.properties"
  touch "$HOME/.hushlogin"
  command -v termux-reload-settings >/dev/null 2>&1 && termux-reload-settings || true
fi

# Liga o MollyPeka em cada terminal novo (bash e zsh)
for RC in "$HOME/.bashrc" "$HOME/.zshrc"; do
  if [[ "$RC" == *zshrc && ! -f "$RC" && "$(basename "${SHELL:-}")" != zsh ]]; then continue; fi
  touch "$RC"
  grep -q '>>> mollypeka-terminal >>>' "$RC" && continue
  {
    echo
    echo "# >>> mollypeka-terminal >>>"
    [[ "$MPT_SO" != android ]] && echo "case \":\$PATH:\" in *\":$BIN:\"*) ;; *) export PATH=\"$BIN:\$PATH\" ;; esac"
    if [[ "$RC" == *bashrc ]]; then
      echo "[ -f \"$DEST/lib/shell.sh\" ] && source \"$DEST/lib/shell.sh\""
    else
      echo "mpt tela 2>/dev/null   # tela de abertura (o prompt da Molly é só no bash)"
    fi
    echo "# <<< mollypeka-terminal <<<"
  } >> "$RC"
done
# Git Bash e Mac leem o .bash_profile, não o .bashrc
if [[ "$MPT_SO" == windows || "$MPT_SO" == mac ]] && ! grep -q 'bashrc' "$HOME/.bash_profile" 2>/dev/null; then
  echo '[ -f ~/.bashrc ] && . ~/.bashrc' >> "$HOME/.bash_profile"
fi

ok "MollyPeka Terminal instalado!"
if [[ $SILENCIOSO -eq 0 ]]; then
  echo
  if [[ "$MPT_SO" == android ]]; then
    info "$(t "Feche e abra o Termux (ou digite %sexec bash%s) para ver o visual novo." "$ROSA" "$R")"
  else
    info "$(t "Abra um terminal novo (ou digite %sexec bash%s) para começar." "$ROSA" "$R")"
  fi
  info "$(t "Para ligar o Claude: %s" "${ROSA}mpt claude${R}")"
  info "$(t "Para ver tudo: %s" "${ROSA}mpt $(c ajuda)${R}")"
fi
