# Cores e mensagens do MollyPeka Terminal
ROSA=$'\033[38;5;205m'
ROSA2=$'\033[38;5;218m'
BRANCO=$'\033[97m'
CINZA=$'\033[90m'
VERDE=$'\033[92m'
VERMELHO=$'\033[91m'
AMARELO=$'\033[93m'
N=$'\033[1m'
R=$'\033[0m'

# Mini Molly para o prompt e mensagens (cabelo preto, olhos vermelhos, boca rosa)
MOLLY_CARA=$'\033[38;5;235m▐\033[48;5;235;38;5;196m•\033[38;5;218m‿\033[38;5;196m•\033[0;38;5;235m▌\033[0m'
MOLLY_CARA_PENSANDO=$'\033[38;5;235m▐\033[48;5;235;38;5;196m•\033[38;5;218m_\033[38;5;196m•\033[0;38;5;235m▌\033[0m'

declare -gA _T 2>/dev/null || true
_tr()    { local k="$*"; printf '%s' "${_T[$k]:-$k}"; }   # tradução de texto fixo

ok()     { printf "%s✔%s %s\n" "$VERDE" "$R" "$(_tr "$*")"; }
erro()   { printf "%s✘%s %s\n" "$VERMELHO" "$R" "$(_tr "$*")" >&2; }
info()   { printf "%s➜%s %s\n" "$ROSA" "$R" "$(_tr "$*")"; }
aviso()  { printf "%s!%s %s\n" "$AMARELO" "$R" "$(_tr "$*")"; }
titulo() { printf "\n%s%s━━ %s ━━%s\n" "$ROSA" "$N" "$(_tr "$*")" "$R"; }

# confirma "pergunta"  -> retorna 0 se o usuário digitar s
confirma() {
  local r
  local sim="s"; [[ "${MPT_IDIOMA:-pt}" == en ]] && sim="y"
  read -rp "${ROSA}?${R} $(_tr "$*") [$sim/N] " r
  [[ $r =~ ^[sSyY] ]]
}

gato() {  # cabeçalho pequeno com a Molly
  local arte
  arte="$(source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/molly_arte.sh" 2>/dev/null; printf '%s' "$MOLLY_ICONE")"
  local i=0 l
  while IFS= read -r l; do
    case $i in
      1) printf '%s   %sMollyPeka Terminal%s %s%s%s\n' "$l" "$N" "$R" "$CINZA" "${MPT_VERSAO:-}" "$R" ;;
      2) printf '%s   %s%s %smpt %s%s\n' "$l" "$CINZA" "$(_tr "digite")" "$ROSA" "$(c ajuda 2>/dev/null || echo ajuda)" "$R" ;;
      *) printf '%s\n' "$l" ;;
    esac
    i=$((i+1))
  done <<<"$arte"
  echo
}
