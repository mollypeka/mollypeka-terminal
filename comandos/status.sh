source "$MPT_RAIZ/lib/claude.sh"

principal() {
  _s() { local r; r="$(_tr "$1")"; printf "  %s%s%*s%s %s\n" "$CINZA" "$r" $(( 14 - ${#r} )) "" "$R" "$2"; }
  titulo "Status"
  _s "Pasta" "$(pwd)"
  if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    local mud; mud="$(git status --porcelain | wc -l | tr -d ' ')"
    _s "Git" "$(git branch --show-current) ($(t "%s alterações não salvas" "$mud"))"
  fi
  _s "Espaço livre" "$(df -h "$HOME" 2>/dev/null | awk 'NR==2{print $4}')"
  if claude_instalado; then
    _s "Claude" "${VERDE}Claude Code${R} ($(_tr "sua conta"))"
  elif [[ -n "${ANTHROPIC_API_KEY:-}" || -n "$(cfg_get chave_api 2>/dev/null)" ]]; then
    _s "Claude" "${VERDE}API${R} ($(cfg_get modelo 2>/dev/null || echo claude-sonnet-5-5))"
  else
    _s "Claude" "${AMARELO}$(_tr "desligado")${R} (mpt claude $(_tr instalar))"
  fi
  _s "Extensões" "$(find "$MPT_HOME/ext" -mindepth 2 -maxdepth 2 -name run 2>/dev/null | wc -l | tr -d ' ')"
  _s "Tema" "$(cfg_get tema 2>/dev/null || echo mollypeka)"
  _s "Idioma" "$MPT_IDIOMA"
}
