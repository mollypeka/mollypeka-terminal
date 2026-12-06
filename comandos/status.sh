source "$MPT_RAIZ/lib/claude.sh"

principal() {
  gato
  titulo "Status"
  printf "  %-14s %s\n" "Pasta atual:" "$(pwd)"
  if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    local mud; mud="$(git status --porcelain | wc -l | tr -d ' ')"
    printf "  %-14s %s (%s alterações não salvas)\n" "Git:" "$(git branch --show-current)" "$mud"
  fi
  printf "  %-15s %s\n" "Espaço livre:" "$(df -h "$HOME" 2>/dev/null | awk 'NR==2{print $4}')"
  if claude_instalado; then
    printf "  %-14s %sClaude Code%s (sua conta)\n" "Claude:" "$VERDE" "$R"
  elif [[ -n "${ANTHROPIC_API_KEY:-}" || -n "$(cfg_get chave_api 2>/dev/null)" ]]; then
    printf "  %-14s %sconfigurado%s (%s)\n" "Claude:" "$VERDE" "$R" "$(cfg_get modelo 2>/dev/null || echo claude-sonnet-5-5)"
  else
    printf "  %-14s %sfalta a chave%s (mpt claude instalar)\n" "Claude:" "$AMARELO" "$R"
  fi
  local n; n="$(find "$MPT_HOME/ext" -mindepth 2 -maxdepth 2 -name run 2>/dev/null | wc -l | tr -d ' ')"
  printf "  %-15s %s\n" "Extensões:" "$n"
  printf "  %-14s %s\n" "Tema:" "$(cfg_get tema 2>/dev/null || echo mollypeka)"
}
