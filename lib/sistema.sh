# Detecta o sistema e deixa os comandos iguais em todos:
# Android (Termux), Linux, Mac, Windows (Git Bash) e WSL.

mpt_detectar_so() {
  if [[ -n "${PREFIX:-}" && "$PREFIX" == *com.termux* ]]; then echo android; return; fi
  case "$(uname -s 2>/dev/null)" in
    Darwin) echo mac ;;
    MINGW*|MSYS*|CYGWIN*) echo windows ;;
    Linux) if grep -qi microsoft /proc/version 2>/dev/null; then echo wsl; else echo linux; fi ;;
    *) echo linux ;;
  esac
}
MPT_SO="${MPT_SO:-$(mpt_detectar_so)}"
export MPT_SO

mpt_nome_so() {
  case "$MPT_SO" in
    android) echo "Android (Termux)" ;; mac) echo "macOS" ;; windows) echo "Windows (Git Bash)" ;;
    wsl) echo "Windows (WSL)" ;; *) echo "Linux" ;;
  esac
}

# onde o MollyPeka fica instalado
if [[ "$MPT_SO" == android ]]; then
  MPT_BASE="$PREFIX"
else
  MPT_BASE="$HOME/.local"
fi

# ---------- compatibilidade (Mac usa ferramentas BSD; Windows Git Bash tem menos coisas) ----------
mpt_mtime() {  # data de modificação de um arquivo (segundos)
  stat -c %Y "$1" 2>/dev/null || stat -f %m "$1" 2>/dev/null || echo 0
}

mpt_id() {  # número único para pedidos
  local n; n="$(date +%s%N 2>/dev/null)"
  [[ "$n" =~ ^[0-9]+$ ]] || n="$(date +%s)$RANDOM$RANDOM"
  printf '%s' "$n"
}

mpt_sed_i() {  # sed -i que funciona no Linux e no Mac
  if sed --version >/dev/null 2>&1; then sed -i "$@"; else sed -i '' "$@"; fi
}

if ! command -v timeout >/dev/null 2>&1; then
  if command -v gtimeout >/dev/null 2>&1; then
    timeout() { gtimeout "$@"; }
  else
    timeout() { shift; "$@"; }   # sem limite de tempo, mas funciona
  fi
  export -f timeout 2>/dev/null
fi
