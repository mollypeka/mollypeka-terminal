# mpt chave [modelo <nome>]
principal() {
  if [[ "${1:-}" == "modelo" ]]; then
    [[ -z "${2:-}" ]] && { info "Modelo atual: $(cfg_get modelo || true) (padrão claude-sonnet-5-5)"; return 0; }
    cfg_set modelo "$2" && ok "Modelo trocado para $2"; return 0
  fi
  titulo "Chave da API do Claude"
  echo "  Crie em: console.anthropic.com > API Keys"
  echo "  (a API é cobrada à parte da assinatura do app do Claude)"
  local k
  read -rsp "${ROSA}?${R} Cole a chave (não aparece na tela): " k; echo
  [[ -z "$k" ]] && { aviso "Nada colado."; return 1; }
  cfg_set chave_api "$k" && ok "Chave salva em $MPT_CFG (só você lê)."
}
