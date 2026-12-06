# Idiomas do MollyPeka Terminal
# - Detecta o idioma do celular (ou usa "mpt idioma xx")
# - t "texto em português" [args]  -> imprime traduzido (cai no português se faltar tradução)
# - c <comando-interno>             -> nome do comando no idioma atual (para a ajuda)
# Traduções ficam em idiomas/<xx>.sh. Para adicionar um idioma, copie en.sh e traduza.

MPT_IDIOMAS="pt en es"

mpt_detectar_idioma() {
  local l=""
  [[ -f "${MPT_HOME:-$HOME/.mpt}/config" ]] && l="$(grep -m1 '^idioma=' "${MPT_HOME:-$HOME/.mpt}/config" | cut -d= -f2)"
  [[ -z "$l" ]] && l="${MPT_LANG:-}"
  [[ -z "$l" ]] && command -v getprop >/dev/null 2>&1 && l="$(getprop persist.sys.locale 2>/dev/null)"
  [[ -z "$l" ]] && command -v getprop >/dev/null 2>&1 && l="$(getprop ro.product.locale 2>/dev/null)"
  [[ -z "$l" ]] && l="${LC_ALL:-${LANG:-}}"
  l="${l:0:2}"; l="${l,,}"
  case " $MPT_IDIOMAS " in *" $l "*) ;; *) l=en ;; esac
  [[ -z "${l// /}" ]] && l=en
  printf '%s' "$l"
}

MPT_IDIOMA="$(mpt_detectar_idioma)"
declare -gA _T=() _C=()
_I18N_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/idiomas"
[[ "$MPT_IDIOMA" != pt && -f "$_I18N_DIR/$MPT_IDIOMA.sh" ]] && source "$_I18N_DIR/$MPT_IDIOMA.sh"

t() {
  local s="${_T[$1]:-$1}"; shift
  # shellcheck disable=SC2059
  printf -- "$s" "$@"
}

c() { printf '%s' "${_C[$1]:-$1}"; }

# Converte um comando digitado em qualquer idioma para o nome interno
mpt_comando_interno() {
  local dig="$1" linha
  while IFS='|' read -r linha_int resto; do
    [[ -z "$linha_int" || "$linha_int" == \#* ]] && continue
    local a; IFS=',' read -ra lista <<<"$resto"
    for a in "${lista[@]}"; do
      [[ "$a" == "$dig" ]] && { printf '%s' "$linha_int"; return 0; }
    done
  done < "$_I18N_DIR/comandos.txt"
  printf '%s' "$dig"
}
