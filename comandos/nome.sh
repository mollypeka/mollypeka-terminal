# mpt nome <seu nome>  -> aparece na tela de abertura
principal() {
  local n="$*"
  [[ -z "$n" ]] && { info "Nome atual: $(cfg_get nome 2>/dev/null || echo '(nenhum)')"; echo "Uso: mpt nome Fabio"; return 0; }
  n="${n//[^[:alnum:] _-]/}"
  cfg_set nome "${n:0:20}" && ok "Pronto, ${n:0:20}! Abra uma nova sessão para ver."
}
