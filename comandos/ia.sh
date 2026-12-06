# mpt ia "pergunta"     ou     comando 2>&1 | mpt ia "o que deu errado?"
source "$MPT_RAIZ/lib/claude.sh"

principal() {
  local pergunta="$*" entrada=""
  if [[ -p /dev/stdin || -f /dev/stdin ]]; then
    entrada="$(tail -c 20000)"   # o que veio pelo "|"
  fi
  if [[ -z "$pergunta" && -z "$entrada" ]]; then
    echo "$(_tr 'Uso: mpt ia "sua pergunta"   ou   comando 2>&1 | mpt ia')"
    return 1
  fi
  [[ -z "$pergunta" ]] && pergunta="Explique esta saída do terminal e, se for erro, diga como corrigir."
  [[ -n "$entrada" ]] && pergunta="$pergunta"$'\n\nSaída do terminal:\n```\n'"$entrada"$'\n```'

  printf "%s %s%s%s\r" "$MOLLY_CARA_PENSANDO" "$CINZA" "$(_tr "pensando...")" "$R"
  local resp
  resp="$(claude_pergunta "$pergunta")" || return 1
  printf "\033[K"
  printf "%s%sClaude:%s\n%s\n" "$ROSA" "$N" "$R" "$resp"
}
