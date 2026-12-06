# mpt tela [completa|simples|desligada]   -> mostra ou muda a tela de abertura
source "$MPT_RAIZ/lib/tela.sh"

principal() {
  local m="${1:-}"
  case "$m" in full|completo) m=completa ;; simple|simple) m=simples ;; off|apagada) m=desligada ;; esac
  case "$m" in
    "") tela_mostrar ;;
    completa|simples|desligada)
      cfg_set tela "$m"; ok "$(t "Tela de abertura: %s" "$m")"; [[ "$m" != desligada ]] && tela_mostrar ;;
    *) echo "$(_tr "Uso: mpt tela [completa|simples|desligada]")"; return 1 ;;
  esac
}
