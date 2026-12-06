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

_molly_voz_testar() {
  echo; molly_rosto normal
  molly_falar "$(t "Oi! Essa é a minha voz agora. Gostou, %s?" "$(cfg_get nome 2>/dev/null || echo '')")" feliz
}

_molly_voz_neural() {
  local nome="${1:-}"
  if ! tem edge-tts; then
    titulo "Instalando a voz neural"
    info "Precisa de internet e leva uns minutos na primeira vez."
    pkg_instalar python mpv >/dev/null 2>&1 || pkg_instalar python mpv || return 1
    # instala sem compilar nada (mais rápido e não falha no Android)
    AIOHTTP_NO_EXTENSIONS=1 YARL_NO_EXTENSIONS=1 MULTIDICT_NO_EXTENSIONS=1 FROZENLIST_NO_EXTENSIONS=1 PROPCACHE_NO_EXTENSIONS=1 \
      pip install -q edge-tts || { erro "Não consegui instalar a voz neural."; return 1; }
  fi
  cfg_set molly_motor neural
  [[ -n "$nome" ]] && cfg_set molly_voz_nome "$nome"
  cfg_set molly_voz sim
  ok "$(t "Voz neural ligada: %s" "$(cfg_get molly_voz_nome 2>/dev/null | grep . || molly_voz_neural_padrao)")"
  aviso "A voz neural usa a internet. Sem internet, ela volta para a voz do Android."
  _molly_voz_testar
}

_molly_voz_lista() {
  titulo "Vozes neurais"
  if tem edge-tts; then
    edge-tts --list-voices 2>/dev/null | awk -v l="$(_molly_lang_voz)" 'index($1,l)==1 {printf "  %-36s %s\n", $1, $2}'
  else
    case "$MPT_IDIOMA" in
      en) echo "  en-US-AvaNeural  en-US-JennyNeural  en-US-AriaNeural  en-US-EmmaNeural" ;;
      es) echo "  es-MX-DaliaNeural  es-ES-ElviraNeural  es-AR-ElenaNeural  es-CO-SalomeNeural" ;;
      *)  echo "  pt-BR-FranciscaNeural  pt-BR-ThalitaMultilingualNeural  pt-BR-BrendaNeural"
          echo "  pt-BR-GiovannaNeural  pt-BR-LeticiaNeural  pt-BR-ManuelaNeural  pt-BR-YaraNeural" ;;
    esac
  fi
  echo; printf '  %s%s%s\n' "$CINZA" "$(t "Para escolher: %s" "mpt molly voz neural <nome>")" "$R"
}

_molly_voz_android() {
  cfg_set molly_motor android
  if [[ -n "${1:-}" ]]; then cfg_set molly_motor_android "$1"; ok "$(t "Motor de voz: %s" "$1")"; _molly_voz_testar; return; fi
  titulo "Motores de voz do Android"
  if tem termux-tts-engines; then
    termux-tts-engines 2>/dev/null | jq -r '.[] | "  \(.name)  (\(.label))"' 2>/dev/null
  fi
  echo; printf '  %s%s%s\n' "$CINZA" "$(t "Para escolher: %s" "mpt molly voz android <nome>")" "$R"
}

_molly_voz() {
  case "${1:-}" in
    on|sim|ligar|si)               cfg_set molly_voz sim; ok "Voz ligada." ;;
    off|nao|não|desligar|no)       cfg_set molly_voz nao; ok "Voz desligada." ;;
    neural|natural)                _molly_voz_neural "${2:-}" ;;
    vozes|voices|voces|lista|list) _molly_voz_lista ;;
    android|sistema|system)        _molly_voz_android "${2:-}" ;;
    testar|test|probar)            _molly_voz_testar ;;
    *)
      titulo "Voz da Molly"
      printf '  %-34s %s\n' "mpt molly voz neural" "$(_tr "voz natural (recomendado)")"
      printf '  %-34s %s\n' "mpt molly voz vozes" "$(_tr "lista as vozes naturais")"
      printf '  %-34s %s\n' "mpt molly voz neural <nome>" "$(_tr "escolhe outra voz natural")"
      printf '  %-34s %s\n' "mpt molly voz android" "$(_tr "usa a voz do Android")"
      printf '  %-34s %s\n' "mpt molly voz testar" "$(_tr "ouve como ela está falando")"
      printf '  %-34s %s\n' "mpt molly voz on|off" "$(_tr "liga ou desliga a voz")"
      ;;
  esac
}

principal() {
  local a="${1:-}"
  case "$a" in
    "")                       _molly_conversa ;;
    ouvir|listen|escuchar)    _molly_pronta || return 1; tem termux-speech-to-text || { aviso "Instale o app Termux:API e rode: pkg install termux-api"; return 1; }
                              local m; m="$(molly_ouvir voz)"; [[ -n "$m" ]] && molly_responder "$m" ;;
    voz|voice)                shift; _molly_voz "$@" ;;
    memoria|memória|memory)   _molly_memoria ;;
    esquecer|forget|olvidar)  _molly_esquecer "${2:-}" ;;
    atalho|shortcut|atajo)    _molly_atalho ;;
    *)                        _molly_pronta || return 1; molly_responder "$*" ;;
  esac
}
