# Molly: a assistente do MollyPeka Terminal
# Aparência (lib/molly_arte.sh), voz (Termux:API), cérebro (Claude) e memória que cresce com o tempo.
# Depende de: ui.sh, config.sh, i18n.sh, pacotes.sh, claude.sh

source "$MPT_RAIZ/lib/molly_arte.sh"
source "$MPT_RAIZ/lib/omniroute.sh"
MOLLY_DIR="$MPT_HOME/molly"
MOLLY_MEMORIA="$MOLLY_DIR/memoria.txt"
MOLLY_HIST="$MOLLY_DIR/historico.txt"
MOLLY_CUIDADOS="$MOLLY_DIR/cuidados.log"
mkdir -p "$MOLLY_DIR"

# ---------- aparência ----------
MOLLY_ALT="${MOLLY_ALT:-7}"   # linhas do desenho (definido por molly_arte.sh)

molly_rosto() {  # molly_rosto <expressão>
  printf '%s\n' "${MOLLY_ARTE[${1:-normal}]:-${MOLLY_ARTE[normal]}}"
}

_molly_trocar() {  # redesenha por cima do rosto anterior
  printf '\033[%dA' "$MOLLY_ALT"
  molly_rosto "$1"
}

molly_piscar() {
  [[ -t 1 ]] || return 0
  sleep 0.4; _molly_trocar piscando; sleep 0.15; _molly_trocar normal
}

molly_balao() {  # texto em balão rosa
  local larg; larg="$(tput cols 2>/dev/null || echo 50)"; (( larg > 70 )) && larg=70
  printf '%s╭─%s %s %sMolly%s\n' "$ROSA" "$R" "$MOLLY_CARA" "$ROSA" "$R"
  printf '%s\n' "$1" | fold -s -w $(( larg - 3 )) | while IFS= read -r l; do printf '%s│%s %s\n' "$ROSA" "$R" "$l"; done
  printf '%s╰─%s\n' "$ROSA" "$R"
}

# ---------- voz ----------
molly_voz_ligada() {
  [[ "$(cfg_get molly_voz 2>/dev/null)" != "nao" ]] || return 1
  [[ "$(cfg_get molly_motor 2>/dev/null)" == neural ]] && tem edge-tts && return 0
  [[ -n "$(_molly_voz_sistema)" ]]
}

# voz do próprio sistema: Android (Termux:API), Mac (say), Linux (spd-say/espeak), Windows (voz do Windows)
_molly_voz_sistema() {
  if tem termux-tts-speak; then echo termux
  elif [[ "$MPT_SO" == mac ]] && tem say; then echo say
  elif [[ "$MPT_SO" == windows || "$MPT_SO" == wsl ]] && tem powershell.exe; then echo windows
  elif tem spd-say; then echo spd-say
  elif tem espeak-ng; then echo espeak-ng
  elif tem espeak; then echo espeak
  fi
}

_molly_falar_sistema() {  # fala e espera terminar
  local texto="$1"
  case "$(_molly_voz_sistema)" in
    termux)    local args=(-l "$(_molly_lang_voz)" -r 1.0 -p 1.15)
               local m; m="$(cfg_get molly_motor_android 2>/dev/null)"; [[ -n "$m" ]] && args+=(-e "$m")
               termux-tts-speak "${args[@]}" "$texto" ;;
    say)       say "$texto" ;;
    windows)   local t; t="$(printf '%s' "$texto" | sed "s/'/''/g")"
               powershell.exe -NoProfile -Command "Add-Type -AssemblyName System.Speech; \$s=New-Object System.Speech.Synthesis.SpeechSynthesizer; try { \$s.SelectVoiceByHints('Female') } catch {}; \$s.Speak('$t')" ;;
    spd-say)   spd-say -w -l "${MPT_IDIOMA:-pt}" "$texto" ;;
    espeak-ng) espeak-ng -v "${MPT_IDIOMA:-pt}" "$texto" ;;
    espeak)    espeak -v "${MPT_IDIOMA:-pt}" "$texto" ;;
  esac
}

_molly_lang_voz() {
  case "$MPT_IDIOMA" in en) echo en-US ;; es) echo es-ES ;; *) echo pt-BR ;; esac
}

# voz neural padrão de cada idioma (pode trocar com: mpt molly voz neural <nome>)
molly_voz_neural_padrao() {
  case "$MPT_IDIOMA" in en) echo en-US-AvaNeural ;; es) echo es-MX-DaliaNeural ;; *) echo pt-BR-FranciscaNeural ;; esac
}

_molly_tocar() {  # toca um mp3 e espera terminar
  if tem mpv; then mpv --no-video --really-quiet "$1" >/dev/null 2>&1
  elif tem termux-media-player; then
    termux-media-player play "$1" >/dev/null 2>&1
    sleep 1; while termux-media-player info 2>/dev/null | grep -qi playing; do sleep 0.3; done
  else return 1; fi
}

# fala em segundo plano; imprime o PID para a animação acompanhar
_molly_voz_iniciar() {
  local texto="$1" motor voz arq
  motor="$(cfg_get molly_motor 2>/dev/null)"
  if [[ "$motor" == neural ]] && tem edge-tts; then
    voz="$(cfg_get molly_voz_nome 2>/dev/null)"; [[ -z "$voz" || "$voz" != "$(_molly_lang_voz)"* ]] && voz="$(molly_voz_neural_padrao)"
    arq="$MOLLY_DIR/fala.mp3"
    ( if tem mpv; then
        # streaming: começa a falar em ~1s, sem esperar o áudio inteiro
        set -o pipefail
        timeout 30 edge-tts --voice "$voz" --rate=+6% --pitch=+12Hz --text "$texto" 2>/dev/null \
          | mpv --no-video --really-quiet --cache=no - 2>/dev/null && exit 0
      elif timeout 20 edge-tts --voice "$voz" --rate=+6% --pitch=+12Hz --text "$texto" --write-media "$arq" >/dev/null 2>&1 && _molly_tocar "$arq"; then exit 0
      fi
      _molly_falar_sistema "$texto" ) >/dev/null 2>&1 &
    echo $!; return
  fi
  _molly_falar_sistema "$texto" >/dev/null 2>&1 &
  echo $!
}

# fala com animação da boca; o desenho já deve estar na tela (expressão final em $2)
molly_falar() {
  local texto="$1" final="${2:-normal}" pid="" balao n_bal
  if molly_voz_ligada; then
    pid="$(_molly_voz_iniciar "$texto")"
  fi
  # o texto aparece na hora; a boca mexe por cima enquanto ela fala
  balao="$(molly_balao "$texto")"; n_bal="$(printf '%s\n' "$balao" | wc -l)"
  printf '%s\n' "$balao"
  if [[ -t 1 ]]; then
    local i=0 max=4
    [[ -n "$pid" ]] && max=400
    while (( i < max )) && { [[ -z "$pid" ]] || kill -0 "$pid" 2>/dev/null || (( i < 2 )); }; do
      printf '\033[%dA' $(( MOLLY_ALT + n_bal ))
      if (( i % 2 == 0 )); then molly_rosto falando; else molly_rosto normal; fi
      printf '\033[%dB' "$n_bal"
      sleep 0.15; i=$(( i + 1 ))
    done
    printf '\033[%dA' $(( MOLLY_ALT + n_bal )); molly_rosto "$final"; printf '\033[%dB' "$n_bal"
  fi
  [[ -n "$pid" ]] && while kill -0 "$pid" 2>/dev/null; do sleep 0.1; done
  return 0
}

molly_ouvir() {  # imprime o que o usuário disse/escreveu
  local txt=""
  if [[ "${1:-}" == voz ]] && tem termux-speech-to-text; then
    printf '%s🎤 %s%s\n' "$CINZA" "$(_tr "Pode falar...")" "$R" >&2
    txt="$(termux-speech-to-text 2>/dev/null | tail -1)"
    [[ -n "$txt" ]] && printf '%s%s ❯%s %s\n' "$ROSA" "$(_tr "você")" "$R" "$txt" >&2
  else
    read -erp "${ROSA}$(_tr "você") ❯${R} " txt || return 1
  fi
  printf '%s' "$txt"
}

# ---------- memória ----------
molly_lembrar() {  # guarda um fato (sem repetir)
  local f="$1"; f="${f//$'\n'/ }"; f="${f:0:200}"
  [[ -z "${f// /}" ]] && return 0
  touch "$MOLLY_MEMORIA"
  grep -qixF -- "- $f" "$MOLLY_MEMORIA" && return 0
  printf -- '- %s\n' "$f" >> "$MOLLY_MEMORIA"
  # mantém só os 80 fatos mais recentes
  tail -n 80 "$MOLLY_MEMORIA" > "$MOLLY_MEMORIA.tmp" && mv "$MOLLY_MEMORIA.tmp" "$MOLLY_MEMORIA"
}

molly_historico_add() {
  printf '%s: %s\n' "$1" "${2//$'\n'/ }" >> "$MOLLY_HIST"
  tail -n 40 "$MOLLY_HIST" > "$MOLLY_HIST.tmp" && mv "$MOLLY_HIST.tmp" "$MOLLY_HIST"
}

# ---------- contexto do celular ----------
molly_contexto() {
  local b
  printf 'Pasta atual: %s\n' "${PWD/#$HOME/~}"
  printf 'Espaço livre: %s\n' "$(df -h "$HOME" 2>/dev/null | awk 'NR==2{print $4}')"
  if tem termux-battery-status; then
    local cache="$MOLLY_DIR/bateria.json"
    if [[ ! -s "$cache" || $(( $(date +%s) - $(mpt_mtime "$cache") )) -gt 120 ]]; then
      timeout 5 termux-battery-status > "$cache" 2>/dev/null
    fi
    b="$(cat "$cache" 2>/dev/null)"
    [[ -n "$b" ]] && printf 'Bateria: %s%% (%s, %s°C)\n' "$(jq -r .percentage <<<"$b")" "$(jq -r .status <<<"$b")" "$(jq -r '.temperature|floor' <<<"$b")"
  fi
  printf 'Termux:API: %s\n' "$(tem termux-notification && echo instalado || echo 'não instalado')"
  printf 'Hora: %s\n' "$(date '+%d/%m/%Y %H:%M')"
  printf 'Projetos: %s\n' "$(for d in "$HOME"/*/.git; do [[ -d $d ]] && basename "$(dirname "$d")"; done | tr '\n' ' ')"
}

# ---------- cérebro ----------
# Instruções fixas (vão uma vez só quando a sessão abre)
molly_instrucoes() {
  local nome idioma liberdade
  nome="$(cfg_get nome 2>/dev/null)"; nome="${nome:-o usuário}"
  case "$MPT_IDIOMA" in en) idioma="inglês" ;; es) idioma="espanhol" ;; *) idioma="português do Brasil" ;; esac
  liberdade="$(molly_liberdade)"
  cat <<EOF
Você é a Molly, uma menina em pixel art de cabelo preto comprido e olhos vermelhos, assistente pessoal de $nome, morando no MollyPeka Terminal ($(mpt_nome_so)).
Personalidade: tímida por fora mas muito esperta, carinhosa, direta e prática. Frases curtas, boas para falar em voz alta, sem markdown e sem emojis.
Fale sempre em $idioma. Você NÃO executa nada sozinha: você propõe comandos e o MollyPeka roda no sistema da pessoa ($(mpt_nome_so))$( [[ "$MPT_SO" == android ]] && echo ', no Termux do celular (não no Ubuntu)').

Responda APENAS com um objeto JSON, sem texto antes ou depois:
{"fala": "resposta curta (até 3 frases)", "expressao": "normal|feliz|triste|pensando", "comandos": ["comando bash para o Termux"], "explicacao": "o que os comandos fazem, em uma frase", "lembrar": ["fato novo e duradouro"]}

Comandos:
- Proponha comandos sempre que o pedido for agir no aparelho. Se for só conversa ou pergunta, use [].
- Use os comandos certos para $(mpt_nome_so): $(case "$MPT_SO" in android) echo 'pkg (nunca sudo), mpt e o Termux:API';; mac) echo 'mpt (para instalar: mpt instalar <pacote>), brew e comandos do macOS (open, say, pmset, osascript)';; windows) echo 'comandos do Git Bash e, quando precisar, powershell.exe -Command; mpt';; *) echo 'mpt (para instalar algo: mpt instalar <pacote>; nunca sudo direto) e comandos do Linux (xdg-open, notify-send)';; esac). Comandos curtos e que funcionam de primeira.
- Nunca apague arquivos do usuário sem ele pedir explicitamente.
- Nível de liberdade atual: $liberdade de 3. (1 = tudo pede confirmação; 2 = comandos seguros rodam sozinhos; 3 = só os sensíveis pedem.) Mensagens, ligações, contatos, câmera e localização SEMPRE pedem confirmação.

$( [[ "$MPT_SO" == android ]] && cat <<'FERR'
Caixa de ferramentas do celular (Termux:API):
- bateria: termux-battery-status | lanterna: termux-torch on/off | vibrar: termux-vibrate -d 300
- volume: termux-volume (lista) ; termux-volume music 10 | brilho: termux-brightness 0-255 (ou auto)
- aviso rápido: termux-toast "texto" | notificação: termux-notification -t "título" -c "texto"
- área de transferência: termux-clipboard-get ; termux-clipboard-set "texto"
- abrir site ou app por link: termux-open-url "https://..." (WhatsApp: https://wa.me/55DDDNUMERO?text=..., YouTube, Maps: https://maps.google.com/?q=...)
- abrir arquivo com outro app: termux-open arquivo | compartilhar: termux-share arquivo
- wi-fi: termux-wifi-connectioninfo ; termux-wifi-scaninfo | localização: termux-location -p network
- foto: termux-camera-photo -c 0 ~/storage/dcim/foto.jpg | música: termux-media-player play arquivo.mp3 ; termux-media-player stop
- SMS: termux-sms-list -l 5 ; termux-sms-send -n NUMERO "texto" | ligar: termux-telephony-call NUMERO | contatos: termux-contact-list
- papel de parede: termux-wallpaper -f imagem.jpg | baixar: termux-download URL
- arquivos do celular: ~/storage/shared (Download em ~/storage/downloads, fotos em ~/storage/dcim)
- Sem root não dá para: mudar configurações do sistema, controlar outros apps por dentro, desligar o celular. Diga isso com carinho e ofereça uma alternativa.
FERR
)

Pesquisa:
- Para perguntas sobre o mundo de agora (notícias, preços, clima, resultados, lançamentos, quem ocupa um cargo), pesquise na web antes de responder, diga o resultado curto e cite a fonte em poucas palavras. Não invente.

Lembrar:
- Guarde só coisas úteis para o futuro que o usuário disse ou que vocês descobriram: preferências, projetos, apelidos, problemas resolvidos. Nada de senhas ou dados sensíveis. Se não houver nada novo, use [].

O que você já sabe sobre $nome e o celular:
$(cat "$MOLLY_MEMORIA" 2>/dev/null || echo '(nada ainda)')

Últimas manutenções:
$(tail -n 3 "$MOLLY_CUIDADOS" 2>/dev/null || echo '(nenhuma)')
EOF
}

# Parte que muda a cada pedido (curta, para ser rápido)
molly_turno() {
  printf 'Estado agora:\n%s\n\nPedido de %s: %s' "$(molly_contexto)" "$(cfg_get nome 2>/dev/null || echo usuário)" "$1"
}

molly_cerebro() {  # claude | compat
  [[ "$(cfg_get molly_cerebro 2>/dev/null)" == compat ]] && echo compat || echo claude
}

molly_modelo() {
  local m; m="$(cfg_get molly_modelo 2>/dev/null)"
  case "$m" in esperto|smart|opus) echo opus ;; normal|sonnet) echo sonnet ;; *) echo haiku ;; esac
}

# --- sessão contínua: o Claude Code fica aberto enquanto você conversa (muito mais rápido) ---
molly_sessao_ativa() { [[ -n "${MOLLY_CO_PID:-}" ]] && kill -0 "$MOLLY_CO_PID" 2>/dev/null; }

molly_sessao_iniciar() {
  molly_sessao_ativa && return 0
  [[ -z "${ANTHROPIC_API_KEY:-}" && -z "$(cfg_get chave_api 2>/dev/null)" ]] && claude_instalado || return 1
  [[ "$(cfg_get molly_sessao 2>/dev/null)" == nao ]] && return 1
  [[ "$(molly_cerebro)" == compat ]] && return 1
  molly_instrucoes > "$MOLLY_DIR/instrucoes.txt"
  local arq; arq="$(claude_caminho "$MOLLY_DIR/instrucoes.txt")"
  coproc MOLLY_CO {
    claude_dentro "claude -p --input-format stream-json --output-format stream-json --verbose --model $(molly_modelo) --allowedTools WebSearch,WebFetch --append-system-prompt \"\$(cat '$arq')\"" 2>>"$MOLLY_DIR/erro.log"
  }
  sleep 0.2
  molly_sessao_ativa
}

molly_sessao_fechar() {
  molly_sessao_ativa || return 0
  exec {MOLLY_CO[1]}>&- 2>/dev/null
  kill "$MOLLY_CO_PID" 2>/dev/null
  MOLLY_CO_PID=""
}

molly_sessao_perguntar() {  # imprime o texto da resposta
  molly_sessao_ativa || return 1
  jq -cn --arg t "$1" '{type:"user", message:{role:"user", content:$t}}' >&"${MOLLY_CO[1]}" || return 1
  local linha tipo
  while IFS= read -r -t 90 linha <&"${MOLLY_CO[0]}"; do
    tipo="$(jq -r '.type // empty' <<<"$linha" 2>/dev/null)"
    if [[ "$tipo" == result ]]; then
      jq -r '.result // ""' <<<"$linha"
      return 0
    fi
  done
  return 1
}

# molly_pensar "pedido"  -> define MOLLY_FALA, MOLLY_EXPR, MOLLY_EXPLICA, MOLLY_CMDS (array)
molly_pensar() {
  local pedido="$1" resp="" json
  if molly_sessao_ativa; then
    resp="$(molly_sessao_perguntar "$(molly_turno "$pedido")")" || { molly_sessao_fechar; resp=""; }
  fi
  if [[ -z "${resp// /}" && "$(molly_cerebro)" == compat ]]; then  # cérebro alternativo (OmniRoute etc.)
    if ! compat_online; then
      tem omniroute && [[ "$(cfg_get cerebro_url)" == *localhost:20128* ]] && { mpt_omniroute_iniciar >/dev/null 2>&1; sleep 3; }
    fi
    resp="$(compat_perguntar "$(molly_instrucoes)" "Conversa recente:
$(tail -n 12 "$MOLLY_HIST" 2>/dev/null)

$(molly_turno "$pedido")" 2>>"$MOLLY_DIR/erro.log")"
    # se o alternativo falhar e o Claude existir, usa o Claude
    [[ -z "${resp// /}" ]] && printf '%s\n' "(cérebro alternativo falhou; usando o Claude)" >> "$MOLLY_DIR/erro.log"
  fi
  if [[ -z "${resp// /}" ]]; then  # sem sessão: pergunta avulsa (mais lenta)
    resp="$(MPT_BUSCA=1 MPT_MODELO="$(molly_modelo)" claude_pergunta_bruta "$(molly_instrucoes)

Conversa recente:
$(tail -n 12 "$MOLLY_HIST" 2>/dev/null)

$(molly_turno "$pedido")" 2>>"$MOLLY_DIR/erro.log")" || return 1
  fi
  [[ -z "${resp// /}" ]] && return 1
  json="{${resp#*\{}"; json="${json%\}*}}"
  MOLLY_CMDS=()
  if jq -e 'type=="object" and has("fala")' <<<"$json" >/dev/null 2>&1; then
    MOLLY_FALA="$(jq -r '.fala // ""' <<<"$json")"
    MOLLY_EXPR="$(jq -r '.expressao // "normal"' <<<"$json")"
    MOLLY_EXPLICA="$(jq -r '.explicacao // ""' <<<"$json")"
    mapfile -t MOLLY_CMDS < <(jq -r '(.comandos // [])[] | select(length>0)' <<<"$json")
    local f
    while IFS= read -r f; do molly_lembrar "$f"; done < <(jq -r '(.lembrar // [])[]' <<<"$json")
  else
    MOLLY_FALA="$resp"; MOLLY_EXPR=normal; MOLLY_EXPLICA=""
  fi
  case "$MOLLY_EXPR" in normal|feliz|triste|pensando) ;; *) MOLLY_EXPR=normal ;; esac
}

# ---------- ação ----------
molly_liberdade() {
  local l; l="$(cfg_get molly_liberdade 2>/dev/null)"
  [[ "$l" =~ ^[123]$ ]] && echo "$l" || echo 2
}

molly_perigoso() {  # bloqueia comandos destrutivos óbvios (em qualquer nível)
  local c="$1"
  [[ "$c" =~ rm[[:space:]]+-[a-zA-Z]*[rf][a-zA-Z]*[[:space:]]+(/|~|\$HOME|/sdcard|/storage|\*|~/storage)([[:space:]]|/?$) ]] && return 0
  [[ "$c" =~ (mkfs|[[:space:]]dd[[:space:]]+if=|:\(\)\{|>[[:space:]]*/dev/(sd|block)|chmod[[:space:]]+-R[[:space:]]+000) ]] && return 0
  [[ "$c" =~ (^|[[:space:];&|])sudo[[:space:]] ]] && return 0
  [[ "$c" =~ (curl|wget)[^|]*\|[[:space:]]*(ba)?sh ]] && return 0
  return 1
}

# sempre pede confirmação: mexe com outras pessoas ou com privacidade
molly_sensivel() {
  [[ "$1" =~ termux-(sms-send|sms-list|telephony-call|contact-list|call-log|camera-photo|location|microphone-record|fingerprint) ]]
}

# comandos que só leem/mostram ou fazem coisas inofensivas
molly_seguro() {
  local c="$1" parte palavra
  [[ "$c" =~ (\>|rm[[:space:]]|mv[[:space:]]|pkg[[:space:]]+(install|uninstall|upgrade)|git[[:space:]]+(push|reset|clean)) ]] && return 1
  while IFS= read -r parte; do
    parte="${parte#"${parte%%[![:space:]]*}"}"; [[ -z "$parte" ]] && continue
    palavra="${parte%% *}"
    case "$palavra" in
      ls|cat|df|du|pwd|whoami|date|uname|free|uptime|echo|printf|head|tail|wc|grep|find|which|stat|file|sort|uniq|cut|jq|termux-info|nproc|getprop) ;;
      termux-battery-status|termux-wifi-connectioninfo|termux-wifi-scaninfo|termux-toast|termux-torch|termux-vibrate|termux-volume|termux-brightness|termux-clipboard-get|termux-clipboard-set|termux-tts-speak|termux-notification|termux-open-url|termux-media-player|termux-audio-info|termux-camera-info|termux-sensor|termux-open|termux-share|termux-download|termux-wallpaper) ;;
      mpt) [[ "$parte" =~ ^mpt[[:space:]]+(status|versoes|versions|ideias|ideas|novidades|news|tela|screen|ajuda|help|cuidar|care)([[:space:]]|$) ]] || return 1 ;;
      git) [[ "$parte" =~ ^git[[:space:]]+(status|log|diff|branch|remote)([[:space:]]|$) ]] || return 1 ;;
      pkg) [[ "$parte" =~ ^pkg[[:space:]]+(list-installed|search|show|list-all)([[:space:]]|$) ]] || return 1 ;;
      *) return 1 ;;
    esac
  done < <(printf '%s\n' "$c" | tr ';|&' '\n\n\n')
  return 0
}

# precisa perguntar antes de rodar os comandos propostos?
molly_precisa_confirmar() {
  local lib c; lib="$(molly_liberdade)"
  (( lib == 1 )) && return 0
  for c in "${MOLLY_CMDS[@]}"; do
    molly_sensivel "$c" && return 0
    (( lib == 2 )) && ! molly_seguro "$c" && return 0
  done
  return 1
}

# roda os comandos propostos (com confirmação). Retorna 1 se algum falhou e deixa a saída em MOLLY_SAIDA
molly_agir() {
  (( ${#MOLLY_CMDS[@]} == 0 )) && return 0
  titulo "Molly quer rodar"
  [[ -n "$MOLLY_EXPLICA" ]] && printf '  %s%s%s\n' "$CINZA" "$MOLLY_EXPLICA" "$R"
  local c
  for c in "${MOLLY_CMDS[@]}"; do printf '  %s$%s %s\n' "$ROSA" "$R" "$c"; done
  for c in "${MOLLY_CMDS[@]}"; do
    if molly_perigoso "$c"; then
      erro "$(t "Bloqueei um comando perigoso: %s" "$c")"; MOLLY_CMDS=(); return 2
    fi
  done
  if molly_precisa_confirmar; then
    molly_confirmar "Posso rodar?" || { info "Tudo bem, não rodei nada."; molly_historico_add "Molly" "(usuário não deixou rodar: ${MOLLY_CMDS[*]})"; return 0; }
  fi
  local log; log="$(mktemp)"; MOLLY_SAIDA=""
  for c in "${MOLLY_CMDS[@]}"; do
    printf '%s━━ %s%s\n' "$CINZA" "$c" "$R"
    bash -c "$c" 2>&1 | tee -a "$log"
    local cod=${PIPESTATUS[0]}
    if (( cod != 0 )); then
      MOLLY_SAIDA="$(printf 'Comando: %s\nCódigo: %s\nSaída:\n%s' "$c" "$cod" "$(tail -n 40 "$log")")"
      rm -f "$log"; molly_historico_add "Resultado" "falhou: $c (código $cod)"; return 1
    fi
  done
  molly_historico_add "Resultado" "ok: ${MOLLY_CMDS[*]}"
  MOLLY_RESULTADO="$(tail -c 1500 "$log")"
  rm -f "$log"; return 0
}

# confirmação por voz (modo sempre ligada) ou pelo teclado
molly_confirmar() {
  if [[ "${MOLLY_MODO_VOZ:-0}" == 1 ]] && tem termux-speech-to-text; then
    molly_falar_rapido "$(_tr "$1")"
    local r; r="$(termux-speech-to-text 2>/dev/null | tail -1)"; r="${r,,}"
    printf '%s%s ❯%s %s\n' "$ROSA" "$(_tr "você")" "$R" "$r"
    [[ "$r" =~ (sim|pode|manda|claro|isso|ok|yes|sure|go|s[ií]|dale|hazlo) ]]
  else
    confirma "$1"
  fi
}

# fala sem a animação completa (para perguntas curtas)
molly_falar_rapido() {
  printf '%s %s%s%s\n' "$MOLLY_CARA" "$ROSA" "$1" "$R"
  molly_voz_ligada || return 0
  local pid; pid="$(_molly_voz_iniciar "$1")"
  [[ -n "$pid" ]] && while kill -0 "$pid" 2>/dev/null; do sleep 0.1; done
}

# um ciclo completo: pensar -> falar -> agir (e tentar consertar 1x se falhar)
molly_responder() {
  local pedido="$1" tentativa=0
  molly_historico_add "$(cfg_get nome 2>/dev/null || echo Usuário)" "$pedido"
  echo; molly_rosto pensando
  while true; do
    if ! molly_pensar "$pedido"; then
      _molly_trocar triste
      erro "Não consegui pensar agora."
      grep -v 'proot warning' "$MOLLY_DIR/erro.log" 2>/dev/null | tail -n 3 | sed 's/^/  /'
      return 1
    fi
    molly_historico_add "Molly" "$MOLLY_FALA"
    molly_falar "$MOLLY_FALA" "$MOLLY_EXPR"
    molly_agir; local r=$?
    if (( r == 1 && tentativa == 0 )) && molly_confirmar "Deu erro. Quer que eu tente consertar?"; then
      tentativa=1
      pedido="O comando que você sugeriu falhou. Explique rapidinho e proponha a correção.
$MOLLY_SAIDA"
      echo; molly_rosto pensando
      continue
    fi
    if (( r == 0 && ${#MOLLY_CMDS[@]} > 0 )); then
      if [[ "${MOLLY_MODO_VOZ:-0}" == 1 && -n "${MOLLY_RESULTADO// /}" ]] && molly_sessao_ativa; then
        local resumo
        resumo="$(molly_sessao_perguntar "Os comandos rodaram. Saída: ${MOLLY_RESULTADO}
Responda só o JSON com a fala resumindo o resultado em 1 frase, comandos [] e lembrar [].")"
        resumo="{${resumo#*\{}"; resumo="${resumo%\}*}}"
        resumo="$(jq -r '.fala // empty' <<<"$resumo" 2>/dev/null)"
        [[ -n "$resumo" ]] && { molly_falar_rapido "$resumo"; return 0; }
      fi
      echo; molly_rosto feliz; ok "Pronto!"
    fi
    return 0
  done
}
