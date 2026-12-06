# mpt chave [modelo <nome>]
principal() {
  if [[ "${1:-}" =~ ^(modelo|model)$ ]]; then
    [[ -z "${2:-}" ]] && { info "$(t "Modelo atual: %s (padrão claude-sonnet-5-5)" "$(cfg_get modelo || true)")"; return 0; }
    cfg_set modelo "$2" && ok "$(t "Modelo trocado para %s" "$2")"; return 0
  fi
  titulo "Chave da API do Claude"
  echo "$(_tr "  Crie em: console.anthropic.com > API Keys")"
  echo "$(_tr "  (a API é cobrada à parte da assinatura do app do Claude)")"
  local k
  read -rsp "${ROSA}?${R} Cole a chave (não aparece na tela): " k; echo
  [[ -z "$k" ]] && { aviso "Nada colado."; return 1; }
  cfg_set chave_api "$k" && ok "$(t "Chave salva em %s (só você lê)." "$MPT_CFG")"
}
