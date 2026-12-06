# mpt tela [completa|simples|desligada]   -> mostra ou muda a tela de abertura
source "$MPT_RAIZ/lib/tela.sh"

principal() {
  case "${1:-}" in
    "") tela_mostrar ;;
    completa|simples|desligada)
      cfg_set tela "$1"; ok "Tela de abertura: $1"; [[ "$1" != desligada ]] && tela_mostrar ;;
    *) echo "Uso: mpt tela [completa|simples|desligada]"; return 1 ;;
  esac
}
