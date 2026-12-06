# mpt idioma [pt|en|es|auto]  -> muda o idioma do terminal
principal() {
  local l="${1:-}"
  if [[ -z "$l" ]]; then
    info "$(t "Idioma atual: %s" "$MPT_IDIOMA")"
    echo "$(_tr "  pt  Português")"
    echo "$(_tr "  en  English")"
    echo "$(_tr "  es  Español")"
    echo "$(_tr "  auto")"
    return 0
  fi
  l="${l,,}"
  if [[ "$l" == auto ]]; then
    grep -v '^idioma=' "$MPT_CFG" > "$MPT_CFG.tmp" 2>/dev/null; mv "$MPT_CFG.tmp" "$MPT_CFG" 2>/dev/null
    MPT_IDIOMA="$(mpt_detectar_idioma)"
  else
    case " $MPT_IDIOMAS " in *" $l "*) ;; *) erro "$(t "Idioma não suportado: %s" "$l")"; return 1 ;; esac
    cfg_set idioma "$l"; MPT_IDIOMA="$l"
  fi
  # recarrega as traduções para responder já no idioma novo
  declare -gA _T=() _C=()
  [[ "$MPT_IDIOMA" != pt && -f "$_I18N_DIR/$MPT_IDIOMA.sh" ]] && source "$_I18N_DIR/$MPT_IDIOMA.sh"
  ok "$(t "Idioma: %s" "$MPT_IDIOMA")"
}
