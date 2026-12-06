# Tela de abertura do MollyPeka Terminal (estilo painel, se adapta à largura do celular)
# Depende de: ui.sh, config.sh, i18n.sh

MPT_REPO="${MPT_REPO:-mollypeka/mollypeka-terminal}"

_tam() {   # largura visível (sem cores)
  local s; s="$(printf '%s' "$1" | sed $'s/\033\\[[0-9;]*[A-Za-z]//g')"
  printf '%s' "${#s}"
}

_lin() {   # _lin <largura> <texto>  -> "│ texto      │"
  local w="$1" t="$2" n
  n=$(( w - 4 - $(_tam "$t") )); (( n < 0 )) && n=0
  printf "%s│%s %s%*s %s│%s\n" "$ROSA" "$R" "$t" "$n" "" "$ROSA" "$R"
}

_centro() {  # _centro <largura> <texto>
  local w="$1" t="$2" l esq dir
  l=$(_tam "$t"); esq=$(( (w - 2 - l) / 2 )); dir=$(( w - 2 - l - esq ))
  (( esq < 0 )) && esq=0; (( dir < 0 )) && dir=0
  printf "%s│%s%*s%s%*s%s│%s\n" "$ROSA" "$R" "$esq" "" "$t" "$dir" "" "$ROSA" "$R"
}

_topo() {  # _topo <largura> <titulo>
  local w="$1" t=" $2 " n
  n=$(( w - 4 - $(_tam "$t") )); (( n < 0 )) && n=0
  printf "%s╭─%s%s%s%s╮%s\n" "$ROSA" "$N" "$t" "$R$ROSA" "$(printf '─%.0s' $(seq 1 $((n+1))))" "$R"
}

_base() {
  printf "%s╰%s╯%s\n" "$ROSA" "$(printf '─%.0s' $(seq 1 $(( $1 - 2 ))))" "$R"
}

_gato_grande() {  # 5 linhas de pixel art
  local p="$ROSA" b="$BRANCO"
  printf '%s\n' \
    "${p} ▄▀▀▄     ▄▀▀▄ ${R}" \
    "${p} █  ▀▀▀▀▀▀▀  █ ${R}" \
    "${p}█   ${b}●${p}     ${b}●${p}   █${R}" \
    "${p}█      ${ROSA2}▼${p}      █${R}" \
    "${p} ▀▄▄▄▄▄▄▄▄▄▄▄▀ ${R}"
}

_dica() {
  case $(( RANDOM % 8 )) in
    0) printf 'mpt %s site: %s' "$(c novo)" "$(_tr "projeto pronto")" ;;
    1) printf 'mpt %s: %s' "$(c salvar)" "$(_tr "envia tudo pro GitHub")" ;;
    2) printf 'mpt %s <cmd>: %s' "$(c rodar)" "$(_tr "Claude explica erros")" ;;
    3) printf 'cmd 2>&1 | mpt %s: %s' "$(c ia)" "$(_tr "explica a saída")" ;;
    4) printf 'mpt %s: %s' "$(c ext)" "$(_tr "seu próprio comando")" ;;
    5) printf 'mpt %s: %s' "$(c ideias)" "$(_tr "pedidos da comunidade")" ;;
    6) printf 'mpt %s: %s' "$(c tema)" "$(_tr "troca as cores")" ;;
    *) printf 'mpt claude: %s' "$(_tr "Claude Code na sua conta")" ;;
  esac
}

_projetos_recentes() {
  local d
  for d in "$HOME"/*/.git; do
    [[ -d "$d" ]] && printf '%s %s\n' "$(stat -c %Y "$d/.." 2>/dev/null || echo 0)" "$(basename "$(dirname "$d")")"
  done | sort -rn | head -3 | cut -d' ' -f2-
}

# Verifica versão nova no máximo 1x por dia, em segundo plano (não atrasa a abertura)
mpt_checar_versao() {
  local marca="$MPT_HOME/.checado-hoje" hoje; hoje="$(date +%F)"
  [[ "$(cat "$marca" 2>/dev/null)" == "$hoje" ]] && return 0
  printf '%s' "$hoje" > "$marca"
  ( v="$(curl -fsS --max-time 6 "https://raw.githubusercontent.com/$MPT_REPO/main/VERSION" 2>/dev/null | head -1 | tr -d '[:space:]')"
    [[ "$v" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] && printf '%s' "$v" > "$MPT_HOME/versao-remota" ) >/dev/null 2>&1 &
  disown 2>/dev/null || true
}

mpt_tem_atualizacao() {
  local r; r="$(cat "$MPT_HOME/versao-remota" 2>/dev/null)"
  [[ -n "$r" && "$r" != "$MPT_VERSAO" ]] && [[ "$(printf '%s\n%s\n' "$MPT_VERSAO" "$r" | sort -V | tail -1)" == "$r" ]] && printf '%s' "$r"
}

tela_mostrar() {
  local LC_ALL=C.UTF-8 2>/dev/null
  local modo; modo="$(cfg_get tela 2>/dev/null)"; modo="${modo:-completa}"
  case "$modo" in
    desligada) return 0 ;;
    simples)   gato; return 0 ;;
  esac

  local cols; cols="$(tput cols 2>/dev/null || echo 50)"; [[ "$cols" =~ ^[0-9]+$ ]] || cols=50
  local w=$(( cols > 78 ? 78 : cols )); (( w < 34 )) && { gato; return 0; }

  local nome; nome="$(cfg_get nome 2>/dev/null)"
  local ola; ola="$(_tr "Bem-vindo de volta!")"; [[ -n "$nome" ]] && ola="$(t "Bem-vindo de volta, %s!" "$nome")"
  local pasta="${PWD/#$HOME/~}"
  local ia="${AMARELO}$(_tr "Claude desligado")${R}"
  if [[ -L "$HOME/.local/bin/claude" || -x "$HOME/.local/bin/claude" ]]; then ia="${VERDE}$(_tr "Claude Code ligado")${R}"
  elif [[ -n "${ANTHROPIC_API_KEY:-}" || -n "$(cfg_get chave_api 2>/dev/null)" ]]; then ia="${VERDE}Claude API${R}"; fi

  echo
  _topo "$w" "MollyPeka Terminal v$MPT_VERSAO"
  local l; while IFS= read -r l; do _centro "$w" "$l"; done < <(_gato_grande)
  _centro "$w" ""
  _centro "$w" "${N}${ola}${R}"
  _centro "$w" "$ia ${CINZA}·${R} ${CINZA}${pasta:0:$((w-30))}${R}"
  _base "$w"

  _topo "$w" "$(_tr "Dicas")"
  local d; d="$(_dica)"
  _lin "$w" "${CINZA}${d:0:$((w-5))}${R}"
  d="mpt $(c ajuda): $(_tr "todos os comandos")"
  _lin "$w" "${CINZA}${d:0:$((w-5))}${R}"

  local nova; nova="$(mpt_tem_atualizacao)"
  if [[ -n "$nova" ]]; then
    _lin "$w" ""
    _lin "$w" "${ROSA}${N}$(t "Versão %s disponível!" "$nova")${R} ${CINZA}mpt $(c atualizar)${R}"
  fi

  local projs; projs="$(_projetos_recentes)"
  if [[ -n "$projs" ]]; then
    _lin "$w" ""
    _lin "$w" "${ROSA}$(_tr "Projetos recentes")${R}"
    while IFS= read -r l; do _lin "$w" "${CINZA}~/${l:0:$((w-8))}${R}"; done <<<"$projs"
  fi
  _base "$w"
  echo
  mpt_checar_versao
}
