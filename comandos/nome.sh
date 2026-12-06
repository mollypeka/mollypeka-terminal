# mpt nome <seu nome>  -> aparece na tela de abertura
principal() {
  local n="$*"
  [[ -z "$n" ]] && { info "$(t "Nome atual: %s" "$(cfg_get nome 2>/dev/null || echo "$(_tr '(nenhum)')")")"; echo "$(_tr "Uso: mpt nome Fabio")"; return 0; }
  n="${n//[^[:alnum:] _-]/}"
  cfg_set nome "${n:0:20}" && ok "$(t "Pronto, %s! Abra uma nova sessão para ver." "${n:0:20}")"
}
