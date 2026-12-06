# Carregado pelo ~/.bashrc: visual do prompt, banner e atalhos
[[ $- == *i* ]] || return 0

_MPT_RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$_MPT_RAIZ/lib/ui.sh"
MPT_HOME="${MPT_HOME:-$HOME/.mpt}"
source "$_MPT_RAIZ/lib/config.sh"
source "$_MPT_RAIZ/lib/sistema.sh"
source "$_MPT_RAIZ/lib/i18n.sh"
source "$_MPT_RAIZ/lib/tela.sh"
MPT_VERSAO="$(head -1 "$_MPT_RAIZ/VERSION" 2>/dev/null || echo 0.0.0)"

_mpt_ramo() {
  local b; b="$(git branch --show-current 2>/dev/null)" || return
  [[ -n "$b" ]] && printf " (%s)" "$b"
}

PS1='\[\033[38;5;235m\]▐\[\033[48;5;235;38;5;196m\]•\[\033[38;5;218m\]‿\[\033[38;5;196m\]•\[\033[0;38;5;235m\]▌\[\033[0m\] \[\033[97m\]\W\[\033[38;5;218m\]$(_mpt_ramo)\[\033[38;5;205m\] ❯\[\033[0m\] '

command -v mise >/dev/null 2>&1 && eval "$(mise activate bash)"

if ls --color=auto >/dev/null 2>&1; then alias ll='ls -lah --color=auto'; else alias ll='ls -lahG'; fi
alias ..='cd ..'
alias limpar='clear && tela_mostrar'

# Se a manutenção não rodou nas últimas 26h (sem agendador), a Molly faz em segundo plano
_mpt_ult="$(cat "$MPT_HOME/molly/ultimo-cuidado" 2>/dev/null || echo 0)"
if [[ -n "$(cfg_get cuidar_hora 2>/dev/null)" && "$_mpt_ult" =~ ^[0-9]+$ ]] && (( $(date +%s) - _mpt_ult > 93600 )); then
  ( mpt cuidar --auto >/dev/null 2>&1 & ) 2>/dev/null
fi
unset _mpt_ult

# Banner só na primeira abertura da sessão
if [[ -z "${_MPT_BANNER:-}" ]]; then
  export _MPT_BANNER=1
  tela_mostrar
fi
