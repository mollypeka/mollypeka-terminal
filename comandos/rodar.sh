# mpt rodar <comando...>  -> roda; se falhar, oferece explicação do Claude
source "$MPT_RAIZ/lib/claude.sh"

principal() {
  [[ $# -eq 0 ]] && { echo "$(_tr "Uso: mpt rodar npm start")"; return 1; }
  local log; log="$(mktemp)"
  "$@" 2>&1 | tee "$log"
  local codigo=${PIPESTATUS[0]}
  if [[ $codigo -ne 0 ]]; then
    echo
    erro "$(t "O comando terminou com erro (código %s)." "$codigo")"
    if confirma "Quer que o Claude explique e diga como corrigir?"; then
      local p
      p="Rodei no Termux: \`$*\` e terminou com código $codigo. Explique o erro e diga como corrigir."$'\n\nÚltimas linhas da saída:\n```\n'"$(tail -n 80 "$log")"$'\n```'
      printf "%s %s%s%s\r" "$MOLLY_CARA_PENSANDO" "$CINZA" "$(_tr "analisando...")" "$R"
      local resp; resp="$(claude_pergunta "$p")" && printf "\033[K%s%sClaude:%s\n%s\n" "$ROSA" "$N" "$R" "$resp"
    fi
  fi
  rm -f "$log"
  return "$codigo"
}
