# mpt chat  -> conversa contínua com o Claude
source "$MPT_RAIZ/lib/claude.sh"

principal() {
  # Sem chave de API mas com Claude Code: abre o Claude Code completo
  if [[ -z "${ANTHROPIC_API_KEY:-}" && -z "$(cfg_get chave_api 2>/dev/null)" ]] && claude_instalado; then
    source "$MPT_RAIZ/comandos/claude.sh"; principal; return
  fi
  precisa jq || return 1
  gato
  printf "  %s%s%s\n\n" "$CINZA" "$(_tr "Conversa com o Claude. Comandos: /sair  /limpar")" "$R"
  local hist='[]' msg resp
  while true; do
    read -erp "${ROSA}$(_tr "você") ❯${R} " msg || break
    case "$msg" in
      "") continue ;;
      /sair|/exit|/salir|sair|exit) break ;;
      /limpar|/clear|/limpiar) hist='[]'; ok "Conversa limpa."; continue ;;
    esac
    hist=$(jq --arg t "$msg" '. + [{role:"user", content:$t}]' <<<"$hist")
    printf "%s %s%s%s\r" "$MOLLY_CARA_PENSANDO" "$CINZA" "$(_tr "pensando...")" "$R"
    if resp="$(claude_chamar "$hist")"; then
      printf "\033[K%s %s%sClaude ❯%s %s\n\n" "$MOLLY_CARA" "$ROSA2" "$N" "$R" "$resp"
      hist=$(jq --arg t "$resp" '. + [{role:"assistant", content:$t}]' <<<"$hist")
    else
      hist=$(jq '.[:-1]' <<<"$hist")   # desfaz a última pergunta
    fi
  done
  info "Até mais!"
}
