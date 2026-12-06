source "$MPT_RAIZ/comandos/instalar.sh"

principal() {
  local ling="${1:-}"
  [[ -z "$ling" ]] && { echo "Uso: mpt remover <linguagem>"; return 1; }
  local p; p="$(pacote_termux "$ling")"
  confirma "Remover $ling ($p)?" || return 0
  pkg_remover "$p" && ok "$ling removido."
}
