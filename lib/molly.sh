# Molly: a assistente do MollyPeka Terminal
# Aparência (lib/molly_arte.sh), voz (Termux:API), cérebro (Claude) e memória que cresce com o tempo.
# Depende de: ui.sh, config.sh, i18n.sh, pacotes.sh, claude.sh

source "$MPT_RAIZ/lib/molly_arte.sh"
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
  tem termux-tts-speak || { [[ "$(cfg_get molly_motor 2>/dev/null)" == neural ]] && tem edge-tts; }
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
    ( if timeout 20 edge-tts --voice "$voz" --rate=+4% --pitch=+12Hz --text "$texto" --write-media "$arq" >/dev/null 2>&1 && _molly_tocar "$arq"; then :
      else tem termux-tts-speak && termux-tts-speak -l "$(_molly_lang_voz)" "$texto"; fi ) >/dev/null 2>&1 &
    echo $!; return
  fi
  local motor_android; motor_android="$(cfg_get molly_motor_android 2>/dev/null)"
  local args=(-l "$(_molly_lang_voz)" -r 1.0 -p 1.15)
  [[ -n "$motor_android" ]] && args+=(-e "$motor_android")
  termux-tts-speak "${args[@]}" "$texto" >/dev/null 2>&1 &
  echo $!
}

# fala com animação da boca; o desenho já deve estar na tela (expressão final em $2)
molly_falar() {
  local texto="$1" final="${2:-normal}" pid=""
  if molly_voz_ligada; then
    pid="$(_molly_voz_iniciar "$texto")"
  fi
  if [[ -t 1 ]]; then
    local n=$(( ${#texto} / 14 )); (( n < 3 )) && n=3; (( n > 24 )) && n=24
    local i=0
    while (( i < n )) || { [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null && (( i < 120 )); }; do
      if (( i % 2 == 0 )); then _molly_trocar falando; else _molly_trocar normal; fi
      sleep 0.18; i=$(( i + 1 ))
    done
    _molly_trocar "$final"
  fi
  molly_balao "$texto"
  [[ -n "$pid" ]] && while kill -0 "$pid" 2>/dev/null; do sleep 0.2; done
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
    b="$(timeout 5 termux-battery-status 2>/dev/null)"
    [[ -n "$b" ]] && printf 'Bateria: %s%% (%s, %s°C)\n' "$(jq -r .percentage <<<"$b")" "$(jq -r .status <<<"$b")" "$(jq -r '.temperature|floor' <<<"$b")"
  fi
  printf 'Termux:API: %s\n' "$(tem termux-notification && echo instalado || echo 'não instalado')"
  printf 'Projetos: %s\n' "$(for d in "$HOME"/*/.git; do [[ -d $d ]] && basename "$(dirname "$d")"; done | tr '\n' ' ')"
}

# ---------- cérebro ----------
# molly_pensar "pedido"  -> define MOLLY_FALA, MOLLY_EXPR, MOLLY_EXPLICA, MOLLY_CMDS (array)
molly_pensar() {
  local pedido="$1" nome idioma prompt resp json
  nome="$(cfg_get nome 2>/dev/null)"; nome="${nome:-o usuário}"
  case "$MPT_IDIOMA" in en) idioma="inglês" ;; es) idioma="espanhol" ;; *) idioma="português do Brasil" ;; esac

  prompt="Você é a Molly, uma menina em pixel art de cabelo preto comprido e olhos vermelhos, assistente pessoal de $nome, morando no MollyPeka Terminal (Termux no Android).
Personalidade: tímida por fora mas muito esperta, carinhosa, direta e prática. Frases curtas, boas para falar em voz alta, sem markdown e sem emojis.
Fale sempre em $idioma.

Responda APENAS com um objeto JSON, sem texto antes ou depois:
{\"fala\": \"resposta curta (até 3 frases)\", \"expressao\": \"normal|feliz|triste|pensando\", \"comandos\": [\"comando bash para o Termux\"], \"explicacao\": \"o que os comandos fazem, em uma frase\", \"lembrar\": [\"fato novo e duradouro\"]}

Regras para comandos:
- Só proponha comandos quando o pedido exigir agir no celular. Senão, use [].
- Use pkg (nunca apt com sudo, nunca sudo), termux-* do Termux:API e mpt (o próprio terminal: mpt ajuda lista tudo).
- Nunca apague arquivos ou pastas do usuário sem ele pedir isso explicitamente.
- Prefira comandos que mostram o resultado. O usuário vai confirmar antes de rodar.
Pesquisa:
- Para perguntas sobre o mundo de agora (notícias, preços, clima, resultados de jogos, lançamentos, quem ocupa um cargo), pesquise na web antes de responder.
- Na fala, diga o resultado de forma curta e cite a fonte em poucas palavras (ex.: \"segundo o G1\"). Não invente: se não achar, diga que não encontrou.
Regras para lembrar:
- Guarde só coisas úteis para o futuro que o usuário disse ou que vocês descobriram: preferências, projetos, apelidos, problemas resolvidos e como resolveram.
- Nada de senhas, tokens, documentos ou dados sensíveis. Se não houver nada novo, use [].

O que você já sabe sobre $nome e o celular:
$(cat "$MOLLY_MEMORIA" 2>/dev/null || echo '(nada ainda)')

Últimas manutenções:
$(tail -n 3 "$MOLLY_CUIDADOS" 2>/dev/null || echo '(nenhuma)')

Estado agora:
$(molly_contexto)

Conversa recente:
$(tail -n 12 "$MOLLY_HIST" 2>/dev/null)

Pedido de $nome: $pedido"

  resp="$(MPT_BUSCA=1 claude_pergunta_bruta "$prompt" 2>"$MOLLY_DIR/erro.log")" || return 1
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
molly_perigoso() {  # bloqueia comandos destrutivos óbvios
  local c="$1"
  [[ "$c" =~ rm[[:space:]]+-[a-zA-Z]*[rf][a-zA-Z]*[[:space:]]+(/|~|\$HOME|/sdcard|/storage|\*)([[:space:]]|/?$) ]] && return 0
  [[ "$c" =~ (mkfs|[[:space:]]dd[[:space:]]+if=|:\(\)\{|>[[:space:]]*/dev/(sd|block)|chmod[[:space:]]+-R[[:space:]]+000) ]] && return 0
  [[ "$c" =~ (^|[[:space:];&|])sudo[[:space:]] ]] && return 0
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
  confirma "Posso rodar?" || { info "Tudo bem, não rodei nada."; molly_historico_add "Molly" "(usuário não deixou rodar: ${MOLLY_CMDS[*]})"; return 0; }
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
  rm -f "$log"; return 0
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
    if (( r == 1 && tentativa == 0 )) && confirma "Deu erro. Quer que eu tente consertar?"; then
      tentativa=1
      pedido="O comando que você sugeriu falhou. Explique rapidinho e proponha a correção.
$MOLLY_SAIDA"
      echo; molly_rosto pensando
      continue
    fi
    (( r == 0 && ${#MOLLY_CMDS[@]} > 0 )) && { echo; molly_rosto feliz; ok "Pronto!"; }
    return 0
  done
}
