source "$MPT_RAIZ/comandos/instalar.sh"

principal() {
  local ling="${1:-}"
  [[ -z "$ling" ]] && { echo "$(_tr "Uso: mpt remover <linguagem>")"; return 1; }
  local p; p="$(pacote_termux "$ling")"
  confirma "$(t "Remover %s (%s)?" "$ling" "$p")" || return 0
  pkg_remover "$p" && ok "$(t "%s removido." "$ling")"
}
