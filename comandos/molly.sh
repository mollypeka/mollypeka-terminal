# mpt molly                 conversa com a Molly (texto; digite "voz" para falar com ela)
# mpt molly "pedido"        pedido rápido
# mpt molly ouvir           escuta pelo microfone (Termux:API)
# mpt molly voz on|off      liga/desliga a voz dela
# mpt molly memoria         o que ela já aprendeu
# mpt molly esquecer [n]    apaga um fato (ou "tudo")
# mpt molly atalho          cria atalho na tela inicial (Termux:Widget)
source "$MPT_RAIZ/lib/claude.sh"
source "$MPT_RAIZ/lib/molly.sh"
source "$MPT_RAIZ/lib/molly_ponte.sh"

_molly_pronta() {
  precisa jq || return 1
  [[ "$(molly_cerebro)" == compat ]] && return 0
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
  molly_sessao_iniciar >/dev/null 2>&1   # o Claude vai abrindo em segundo plano enquanto ela dá oi
  _molly_ola
  printf '  %s%s%s\n\n' "$CINZA" "$(_tr "Escreva o pedido. Digite voz para falar, sair para terminar.")" "$R"
  local modo=texto msg
  while true; do
    msg="$(molly_ouvir "$modo")" || break
    case "${msg,,}" in
      "") [[ "$modo" == voz ]] && { modo=texto; info "Voltei para o modo texto."; }; continue ;;
      sair|tchau|exit|quit|salir|adiós|adios|bye) break ;;
      voz|voice) if tem termux-speech-to-text; then modo=voz; MOLLY_MODO_VOZ=1; else aviso "Para falar comigo, instale o app Termux:API e rode: pkg install termux-api"; fi; continue ;;
      texto|text) modo=texto; MOLLY_MODO_VOZ=0; continue ;;
    esac
    molly_responder "$msg"
    echo
  done
  molly_sessao_fechar
  echo; molly_rosto piscando; molly_falar "$(_tr "Até mais! Tô aqui se precisar.")" normal
}

# ---------- modo sempre ligada ----------
# Escuta o tempo todo; quando ouve "Molly ...", responde. "Molly, pode descansar" desliga.
_MOLLY_NOMES='molly|moly|mollie|móli|moli|mole|mólly|polly|molle|mo li'

_molly_tira_nome() {  # tira a palavra de ativação e devolve o resto do pedido
  local t="${1,,}"
  t="$(sed -E "s/^.*\b($_MOLLY_NOMES)\b[,.!? ]*//" <<<"$t")"
  printf '%s' "$t"
}

_molly_sempre() {
  _molly_pronta || return 1
  tem termux-speech-to-text || { aviso "Para falar comigo, instale o app Termux:API e rode: pkg install termux-api"; return 1; }
  MOLLY_MODO_VOZ=1
  tem termux-wake-lock && termux-wake-lock
  molly_sessao_iniciar >/dev/null 2>&1
  clear; echo; molly_rosto normal; molly_piscar
  molly_falar "$(_tr "Tô ligada! É só me chamar pelo nome.")" feliz
  printf '  %s%s%s\n\n' "$CINZA" "$(_tr "Diga: Molly, (seu pedido). Para desligar: Molly, pode descansar.")" "$R"
  local ouvido pedido vazios=0
  while true; do
    printf '\r\033[K%s🎤 %s%s' "$CINZA" "$(_tr "ouvindo...")" "$R"
    ouvido="$(timeout 20 termux-speech-to-text 2>>"$MOLLY_DIR/microfone.log" | tail -1)"
    printf '\r\033[K'
    if [[ -z "${ouvido// /}" ]]; then
      vazios=$((vazios+1))
      if (( vazios == 6 )); then
        aviso "Não estou ouvindo nada. Rode: mpt molly microfone"
      fi
      (( vazios > 3 )) && sleep 1; continue
    fi
    vazios=0
    printf '%s  (%s: %s)%s\n' "$CINZA" "$(_tr "ouvi")" "$ouvido" "$R"
    [[ "${ouvido,,}" =~ ($_MOLLY_NOMES) ]] || continue      # não chamou a Molly: ignora
    pedido="$(_molly_tira_nome "$ouvido")"
    if [[ "$pedido" =~ (pode descansar|desliga|desligar|tchau|go to sleep|stop listening|descansa|apágate) ]]; then
      break
    fi
    if [[ -z "${pedido// /}" ]]; then                       # chamou só "Molly": ela pergunta
      molly_falar_rapido "$(_tr "Oi? Pode falar.")"
      pedido="$(termux-speech-to-text 2>/dev/null | tail -1)"
      [[ -z "${pedido// /}" ]] && continue
    fi
    printf '%s%s ❯%s %s\n' "$ROSA" "$(_tr "você")" "$R" "$pedido"
    molly_responder "$pedido"
    echo
  done
  molly_sessao_fechar
  tem termux-wake-unlock && termux-wake-unlock
  echo; molly_rosto piscando; molly_falar "$(_tr "Tá bom, vou descansar. Me chama quando precisar.")" normal
}

_molly_microfone() {
  titulo "Teste do microfone"
  local ok_api=1
  if ! tem termux-speech-to-text; then
    erro "Falta o pacote do Termux:API. Rode: pkg install termux-api"; return 1
  fi
  info "1/3 Conferindo o app Termux:API..."
  if ! timeout 8 termux-battery-status >/dev/null 2>&1; then
    erro "O app Termux:API não respondeu. Ele precisa estar instalado e vir da mesma loja que o Termux (F-Droid ou GitHub)."
    ok_api=0
  else ok "App Termux:API respondendo."; fi
  info "2/3 Fale alguma coisa agora (você tem uns 10 segundos)..."
  local r; r="$(timeout 20 termux-speech-to-text 2>/tmp/mpt-mic-erro | tail -1)"
  if [[ -n "${r// /}" ]]; then
    ok "$(t "Ouvi: %s" "$r")"
    info "3/3 O microfone funciona! Agora teste: mpt molly sempre"
    return 0
  fi
  erro "Não ouvi nada."
  [[ -s /tmp/mpt-mic-erro ]] && sed 's/^/  /' /tmp/mpt-mic-erro | tail -n 3
  titulo "Como resolver"
  echo "  1. $(_tr "Configurações > Apps > Termux:API > Permissões > Microfone > Permitir")"
  echo "  2. $(_tr "Instale ou atualize o app Google (ele faz o reconhecimento de voz)")"
  echo "  3. $(_tr "Configurações > Gerenciamento geral > Teclado e entrada > Reconhecimento de voz: escolha Google")"
  echo "  4. $(_tr "Configurações > Apps > Termux:API > Bateria > Sem restrições")"
  (( ok_api == 0 )) && echo "  5. $(_tr "Reinstale o Termux:API da mesma loja do Termux e rode: pkg install termux-api")"
  echo "  $(_tr "Depois rode de novo: mpt molly microfone")"
  return 1
}

_molly_cerebro_cmd() {
  case "${1:-}" in
    claude)
      cfg_set molly_cerebro claude; ok "Cérebro da Molly: Claude (sua conta)." ;;
    omniroute)
      [[ -n "${2:-}" ]] && cfg_set cerebro_chave "$2"
      cfg_set cerebro_url "http://localhost:20128/v1"; cfg_set cerebro_modelo "${3:-auto}"
      cfg_set molly_cerebro compat
      ok "Cérebro da Molly: OmniRoute."
      tem omniroute || info "$(t "Instale antes: %s" "mpt omniroute instalar")"
      [[ -z "$(cfg_get cerebro_chave 2>/dev/null)" ]] && aviso "Falta a chave: crie no painel (mpt omniroute painel > API Keys) e rode: mpt molly cerebro omniroute <chave>" ;;
    url)
      [[ -z "${2:-}" ]] && { echo "  mpt molly cerebro url <endereço/v1> <modelo> [chave]"; return 1; }
      cfg_set cerebro_url "$2"; cfg_set cerebro_modelo "${3:-auto}"; [[ -n "${4:-}" ]] && cfg_set cerebro_chave "$4"
      cfg_set molly_cerebro compat; ok "$(t "Cérebro da Molly: %s" "$2")" ;;
    *)
      titulo "Cérebro da Molly"
      if [[ "$(molly_cerebro)" == compat ]]; then
        printf '  %s: %s (%s)\n' "$(_tr "Atual")" "$(cfg_get cerebro_url)" "$(cfg_get cerebro_modelo)"
      else printf '  %s: Claude\n' "$(_tr "Atual")"; fi
      echo
      printf '  %-36s %s\n' "mpt molly cerebro claude" "$(_tr "Claude, sua conta (padrão)")"
      printf '  %-36s %s\n' "mpt molly cerebro omniroute <chave>" "$(_tr "IAs gratuitas pelo OmniRoute")"
      printf '  %-36s %s\n' "mpt molly cerebro url <url> <modelo>" "$(_tr "qualquer API compatível com OpenAI")"
      echo; printf '  %s%s%s\n' "$CINZA" "$(_tr "Se o cérebro alternativo falhar, a Molly usa o Claude.")" "$R" ;;
  esac
}

_molly_liberdade_cmd() {
  case "${1:-}" in
    1|2|3) cfg_set molly_liberdade "$1"; ok "$(t "Liberdade da Molly: %s" "$1")" ;;
    *)
      titulo "Liberdade da Molly"
      printf '  %s: %s\n' "$(_tr "Atual")" "$(molly_liberdade)"
      printf '  1  %s\n' "$(_tr "pede confirmação para tudo")"
      printf '  2  %s\n' "$(_tr "comandos seguros rodam sozinhos (padrão)")"
      printf '  3  %s\n' "$(_tr "roda quase tudo sozinha; só o sensível pede confirmação")"
      echo; printf '  %s%s%s\n' "$CINZA" "$(_tr "Comandos perigosos são sempre bloqueados. Mensagens, ligações, contatos, câmera e localização sempre pedem confirmação.")" "$R"
      echo "  mpt molly liberdade 1|2|3" ;;
  esac
}

_molly_modelo_cmd() {
  case "${1:-}" in
    rapido|rápido|fast|rapida) cfg_set molly_modelo rapido;  ok "$(_tr "Modelo rápido (Haiku): respostas mais ágeis.")" ;;
    normal|sonnet)             cfg_set molly_modelo normal;  ok "$(_tr "Modelo normal (Sonnet): equilíbrio.")" ;;
    esperto|smart|opus)        cfg_set molly_modelo esperto; ok "$(_tr "Modelo esperto (Opus): mais inteligente e mais lento.")" ;;
    *) info "$(t "Modelo atual: %s" "$(molly_modelo)")"; echo "  mpt molly modelo rapido|normal|esperto" ;;
  esac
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
    mpt_sed_i "${n}d" "$MOLLY_MEMORIA" && ok "$(t "Esqueci o item %s." "$n")"
  else
    echo "$(_tr "Uso: mpt molly esquecer <n> | tudo")"
  fi
}

_molly_atalho() {
  local dir="$HOME/.shortcuts"
  mkdir -p "$dir/icons" "$dir/tasks"
  printf '#!/data/data/com.termux/files/usr/bin/bash\nexec %s/bin/mpt molly\n' "${PREFIX:-/data/data/com.termux/files/usr}" > "$dir/Molly"
  printf '#!/data/data/com.termux/files/usr/bin/bash\nexec %s/bin/mpt cuidar --auto\n' "${PREFIX:-/data/data/com.termux/files/usr}" > "$dir/tasks/Molly cuidar"
  printf '#!/data/data/com.termux/files/usr/bin/bash\nexec %s/bin/mpt molly sempre\n' "${PREFIX:-/data/data/com.termux/files/usr}" > "$dir/Molly sempre"
  chmod +x "$dir/Molly sempre"; cp "$MPT_RAIZ/arte/molly-feliz.png" "$dir/icons/Molly sempre.png" 2>/dev/null
  chmod +x "$dir/Molly" "$dir/tasks/Molly cuidar"
  cp "$MPT_RAIZ/arte/molly.png" "$dir/icons/Molly.png" 2>/dev/null
  cp "$MPT_RAIZ/arte/molly-feliz.png" "$dir/icons/Molly cuidar.png" 2>/dev/null
  ok "Atalhos criados: Molly, Molly sempre e Molly cuidar."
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
    sempre|always|siempre|ligada) _molly_sempre ;;
    # --- usados pelo app da Molly (respostas em JSON) ---
    --json)                   shift; molly_cliente "$(jq -cn --arg p "$*" '{tipo:"pedido", pedido:$p}')" ;;
    --confirmar)              molly_cliente "$(jq -cn --arg a "${2:-}" --arg r "${3:-sim}" '{tipo:"confirmar", alvo:$a, resposta:$r}')" ;;
    --estado)                 jq -n --arg n "$(cfg_get nome 2>/dev/null)" --arg c "$(molly_cerebro)" --arg l "$(molly_liberdade)" \
                                --argjson s "$(molly_servidor_ativo && echo true || echo false)" --arg v "$MPT_VERSAO" \
                                '{nome:$n, cerebro:$c, liberdade:$l, servidor:$s, versao:$v}' ;;
    servidor|server)          case "${2:-}" in
                                parar|stop) molly_servidor_ativo && molly_cliente '{"tipo":"parar"}' >/dev/null; ok "Servidor da Molly desligado." ;;
                                *) _molly_pronta >/dev/null || return 1; molly_servidor ;;
                              esac ;;
    liberdade|freedom|libertad) _molly_liberdade_cmd "${2:-}" ;;
    microfone|mic|microphone|microfono) _molly_microfone ;;
    cerebro|cérebro|brain)    shift; _molly_cerebro_cmd "$@" ;;
    modelo|model)             _molly_modelo_cmd "${2:-}" ;;
    memoria|memória|memory)   _molly_memoria ;;
    esquecer|forget|olvidar)  _molly_esquecer "${2:-}" ;;
    atalho|shortcut|atajo)    _molly_atalho ;;
    *)                        _molly_pronta || return 1; molly_responder "$*" ;;
  esac
}
