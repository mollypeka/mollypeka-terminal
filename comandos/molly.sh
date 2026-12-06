# mpt molly                 conversa com a Molly (texto; digite "voz" para falar com ela)
# mpt molly "pedido"        pedido rápido
# mpt molly ouvir           escuta pelo microfone (Termux:API)
# mpt molly voz on|off      liga/desliga a voz dela
# mpt molly memoria         o que ela já aprendeu
# mpt molly esquecer [n]    apaga um fato (ou "tudo")
# mpt molly atalho          cria atalho na tela inicial (Termux:Widget)
source "$MPT_RAIZ/lib/claude.sh"
source "$MPT_RAIZ/lib/molly.sh"

_molly_pronta() {
  precisa jq || return 1
  if [[ -z "${ANTHROPIC_API_KEY:-}" && -z "$(cfg_get chave_api 2>/dev/null)" ]] && ! claude_instalado; then
    molly_rosto triste
    molly_balao "$(_tr "Preciso do Claude para pensar. Rode: mpt claude instalar")"
    return 1
  fi
}

_molly_ola() {
  local nome; nome="$(cfg_get nome 2>/dev/null)"
  echo; molly_rosto normal; molly_piscar
  if [[ -n "$nome" ]]; then molly_falar "$(t "Oi, %s! O que eu faço por você?" "$nome")" normal
  else molly_falar "$(_tr "Oi! Eu sou a Molly. O que eu faço por você?")" normal; fi
}

_molly_conversa() {
  _molly_pronta || return 1
  _molly_ola
  printf '  %s%s%s\n\n' "$CINZA" "$(_tr "Escreva o pedido. Digite voz para falar, sair para terminar.")" "$R"
  local modo=texto msg
  while true; do
    msg="$(molly_ouvir "$modo")" || break
    case "${msg,,}" in
      "") [[ "$modo" == voz ]] && { modo=texto; info "Voltei para o modo texto."; }; continue ;;
      sair|tchau|exit|quit|salir|adiós|adios|bye) break ;;
      voz|voice) if tem termux-speech-to-text; then modo=voz; else aviso "Para falar comigo, instale o app Termux:API e rode: pkg install termux-api"; fi; continue ;;
      texto|text) modo=texto; continue ;;
    esac
    molly_responder "$msg"
    echo
  done
  echo; molly_rosto piscando; molly_falar "$(_tr "Até mais! Tô aqui se precisar.")" normal
}

_molly_memoria() {
  titulo "O que a Molly já aprendeu"
  if [[ ! -s "$MOLLY_MEMORIA" ]]; then echo "  $(_tr "Nada ainda. Converse comigo e eu vou aprendendo.")"; return 0; fi
  nl -w3 -s'. ' "$MOLLY_MEMORIA" | sed 's/^/ /'
  echo; printf '  %s%s%s\n' "$CINZA" "$(t "Apagar um: %s · Apagar tudo: %s" "mpt molly esquecer <n>" "mpt molly esquecer tudo")" "$R"
}

_molly_esquecer() {
  local n="${1:-}"
  [[ -s "$MOLLY_MEMORIA" ]] || { info "A memória já está vazia."; return 0; }
  if [[ "$n" =~ ^(tudo|all|todo)$ ]]; then
    confirma "Apagar tudo o que a Molly aprendeu?" || return 0
    : > "$MOLLY_MEMORIA"; : > "$MOLLY_HIST"; ok "Memória apagada."
  elif [[ "$n" =~ ^[0-9]+$ ]]; then
    sed -i "${n}d" "$MOLLY_MEMORIA" && ok "$(t "Esqueci o item %s." "$n")"
  else
    echo "$(_tr "Uso: mpt molly esquecer <n> | tudo")"
  fi
}

_molly_atalho() {
  local dir="$HOME/.shortcuts"
  mkdir -p "$dir/icons" "$dir/tasks"
  printf '#!/data/data/com.termux/files/usr/bin/bash\nexec %s/bin/mpt molly\n' "${PREFIX:-/data/data/com.termux/files/usr}" > "$dir/Molly"
  printf '#!/data/data/com.termux/files/usr/bin/bash\nexec %s/bin/mpt cuidar --auto\n' "${PREFIX:-/data/data/com.termux/files/usr}" > "$dir/tasks/Molly cuidar"
  chmod +x "$dir/Molly" "$dir/tasks/Molly cuidar"
  cp "$MPT_RAIZ/arte/molly.png" "$dir/icons/Molly.png" 2>/dev/null
  cp "$MPT_RAIZ/arte/molly-feliz.png" "$dir/icons/Molly cuidar.png" 2>/dev/null
  ok "Atalhos criados: Molly e Molly cuidar."
  info "Instale o app Termux:Widget (F-Droid) e adicione o widget na tela inicial."
}

principal() {
  local a="${1:-}"
  case "$a" in
    "")                       _molly_conversa ;;
    ouvir|listen|escuchar)    _molly_pronta || return 1; tem termux-speech-to-text || { aviso "Instale o app Termux:API e rode: pkg install termux-api"; return 1; }
                              local m; m="$(molly_ouvir voz)"; [[ -n "$m" ]] && molly_responder "$m" ;;
    voz|voice)                case "${2:-}" in
                                on|sim|ligar|si)    cfg_set molly_voz sim; ok "Voz ligada." ;;
                                off|nao|não|desligar|no) cfg_set molly_voz nao; ok "Voz desligada." ;;
                                *) echo "$(_tr "Uso: mpt molly voz on|off")" ;;
                              esac ;;
    memoria|memória|memory)   _molly_memoria ;;
    esquecer|forget|olvidar)  _molly_esquecer "${2:-}" ;;
    atalho|shortcut|atajo)    _molly_atalho ;;
    *)                        _molly_pronta || return 1; molly_responder "$*" ;;
  esac
}
