# mpt cuidar                 a Molly confere o celular e conserta o que é seguro
# mpt cuidar --auto          modo silencioso (para o agendamento): só notifica
# mpt cuidar agendar 08:00   todo dia nesse horário
# mpt cuidar desagendar      para o agendamento
# mpt cuidar config          liga/desliga backup automático e atualização de pacotes
source "$MPT_RAIZ/lib/claude.sh"
source "$MPT_RAIZ/lib/molly.sh"
source "$MPT_RAIZ/lib/tela.sh"

AUTO=0
_say() { (( AUTO )) || "$@"; }

_cuidar_checar() {
  ACHADOS=(); FEITO=(); local b pct st temp livre usado
  # bateria
  if tem termux-battery-status; then
    b="$(timeout 8 termux-battery-status 2>/dev/null)"
    if [[ -n "$b" ]]; then
      pct="$(jq -r .percentage <<<"$b")"; st="$(jq -r .status <<<"$b")"; temp="$(jq -r '.temperature|floor' <<<"$b")"
      ACHADOS+=("$(t "Bateria %s%% (%s)" "$pct" "$st")")
      (( pct < 20 )) && [[ "$st" != CHARGING ]] && ACHADOS+=("⚠ $(_tr "Bateria baixa, coloque para carregar")")
      (( temp >= 42 )) && ACHADOS+=("⚠ $(t "Celular quente (%s°C), deixe descansar" "$temp")")
    fi
  fi
  # espaço
  usado="$(df "$HOME" 2>/dev/null | awk 'NR==2{gsub("%","",$5); print $5}')"
  livre="$(df -h "$HOME" 2>/dev/null | awk 'NR==2{print $4}')"
  [[ -n "$livre" ]] && ACHADOS+=("$(t "Espaço livre: %s" "$livre")")
  [[ "$usado" =~ ^[0-9]+$ ]] && (( usado >= 90 )) && ACHADOS+=("⚠ $(_tr "Memória quase cheia")")

  # cache de pacotes (seguro limpar)
  local cache="${PREFIX:-/usr}/var/cache/apt/archives"
  if [[ "$MPT_SO" == android && -d "$cache" ]]; then
    local kb; kb="$(du -sk "$cache" 2>/dev/null | cut -f1)"
    if [[ "$kb" =~ ^[0-9]+$ ]] && (( kb > 51200 )); then
      if tem pkg && pkg clean >/dev/null 2>&1; then FEITO+=("$(t "Limpei %s MB de cache de pacotes" "$(( kb / 1024 ))")"); fi
    fi
  fi

  # pacotes do Termux
  if [[ "$MPT_SO" == android ]] && tem apt; then
    local n; n="$(apt list --upgradable 2>/dev/null | grep -c upgradable)"
    if [[ "$n" =~ ^[0-9]+$ ]] && (( n > 0 )); then
      if [[ "$(cfg_get cuidar_pacotes 2>/dev/null)" == sim ]]; then
        if pkg upgrade -y >/dev/null 2>&1; then FEITO+=("$(t "Atualizei %s pacotes do Termux" "$n")"); else ACHADOS+=("⚠ $(_tr "Falhou ao atualizar os pacotes")"); fi
      else
        ACHADOS+=("$(t "%s pacotes podem ser atualizados (pkg upgrade)" "$n")")
      fi
    fi
  fi

  # versão do MollyPeka
  local nova; nova="$(mpt_tem_atualizacao)"
  [[ -n "$nova" ]] && ACHADOS+=("$(t "MollyPeka %s disponível (mpt atualizar)" "$nova")")

  # projetos
  local d nome mud
  for d in "$HOME"/*/.git; do
    [[ -d "$d" ]] || continue
    d="$(dirname "$d")"; nome="$(basename "$d")"
    mud="$(git -C "$d" status --porcelain 2>/dev/null | wc -l | tr -d ' ')"
    (( mud > 0 )) || continue
    if [[ "$(cfg_get cuidar_backup 2>/dev/null)" == sim ]] && git -C "$d" remote get-url origin >/dev/null 2>&1; then
      if git -C "$d" add -A && git -C "$d" commit -qm "Backup automático da Molly $(date '+%d/%m %H:%M')" && \
         GIT_TERMINAL_PROMPT=0 git -C "$d" push -q 2>/dev/null; then
        FEITO+=("$(t "Backup do projeto %s no GitHub" "$nome")")
      else
        ACHADOS+=("⚠ $(t "Não consegui fazer backup de %s" "$nome")")
      fi
    else
      ACHADOS+=("$(t "%s tem %s alterações não salvas" "$nome" "$mud")")
    fi
  done
}

_cuidar_tem_alerta() { local a; for a in "${ACHADOS[@]}"; do [[ "$a" == ⚠* ]] && return 0; done; return 1; }

_cuidar_resumo_local() {
  local r=""
  (( ${#FEITO[@]} )) && r+="$(_tr "Fiz:") $(IFS=';'; echo "${FEITO[*]}"). "
  local alertas=() a; for a in "${ACHADOS[@]}"; do [[ "$a" == ⚠* ]] && alertas+=("${a#⚠ }"); done
  if (( ${#alertas[@]} )); then r+="$(_tr "Atenção:") $(IFS=';'; echo "${alertas[*]}")."
  else r+="$(_tr "Está tudo bem com o celular.")"; fi
  printf '%s' "$r"
}

_cuidar_notificar() {
  local texto="$1" icone="$MPT_RAIZ/arte/molly.png"
  _cuidar_tem_alerta && icone="$MPT_RAIZ/arte/molly-triste.png"
  tem termux-notification || return 0
  termux-notification --id mpt-molly-cuidar --title "Molly ♥" --content "$texto" --image-path "$icone" >/dev/null 2>&1 || \
  termux-notification --id mpt-molly-cuidar --title "Molly" --content "$texto" >/dev/null 2>&1
}

_cuidar_rodar() {
  (( AUTO )) || { echo; molly_rosto pensando; info "Dando uma olhada no seu celular..."; }
  _cuidar_checar
  if (( ! AUTO )); then
    titulo "O que eu vi"
    local a; for a in "${ACHADOS[@]}"; do printf '  • %s\n' "$a"; done
    if (( ${#FEITO[@]} )); then titulo "O que eu fiz"; for a in "${FEITO[@]}"; do printf '  %s✔%s %s\n' "$VERDE" "$R" "$a"; done; fi
  fi

  local resumo; resumo="$(_cuidar_resumo_local)"
  # Se o Claude estiver disponível, a Molly escreve o resumo e aprende com os padrões
  if [[ -n "${ANTHROPIC_API_KEY:-}" || -n "$(cfg_get chave_api 2>/dev/null)" ]] || claude_instalado; then
    MOLLY_CMDS=()
    if molly_pensar "Fiz a manutenção diária do celular. Resuma em no máximo 2 frases para uma notificação e dê 1 dica útil se fizer sentido. NÃO proponha comandos (comandos: []). Se notar um padrão ao comparar com as manutenções anteriores, guarde em lembrar.
Vi: $(printf '%s; ' "${ACHADOS[@]}")
Fiz: $(printf '%s; ' "${FEITO[@]}")"; then
      [[ -n "$MOLLY_FALA" ]] && resumo="$MOLLY_FALA"
    fi
  fi
  printf '%s | %s | %s\n' "$(date '+%Y-%m-%d %H:%M')" "$(printf '%s; ' "${ACHADOS[@]}")" "$(printf '%s; ' "${FEITO[@]}")" >> "$MOLLY_CUIDADOS"
  tail -n 60 "$MOLLY_CUIDADOS" > "$MOLLY_CUIDADOS.tmp" && mv "$MOLLY_CUIDADOS.tmp" "$MOLLY_CUIDADOS"
  date +%s > "$MOLLY_DIR/ultimo-cuidado"

  _cuidar_notificar "$resumo"
  if (( ! AUTO )); then
    echo; local e=feliz; _cuidar_tem_alerta && e=normal
    molly_rosto normal; molly_falar "$resumo" "$e"
  fi
}

_cuidar_agendar() {
  local hora="${1:-08:00}" h m
  [[ "$hora" =~ ^([0-9]{1,2})(:([0-9]{2}))?h?$ ]] || { echo "$(_tr "Uso: mpt cuidar agendar 08:00")"; return 1; }
  h=$((10#${BASH_REMATCH[1]})); m=$((10#${BASH_REMATCH[3]:-0}))
  (( h < 24 && m < 60 )) || { erro "Horário inválido."; return 1; }
  local hm; hm="$(printf '%02d:%02d' "$h" "$m")"
  if [[ "$MPT_SO" == windows ]]; then   # Windows: Agendador de Tarefas
    local bash_exe; bash_exe="$(cygpath -w "$(command -v bash)" 2>/dev/null || echo bash.exe)"
    schtasks.exe //Create //F //SC DAILY //ST "$hm" //TN "MollyPeka cuidar" \
      //TR "\"$bash_exe\" -lc 'mpt cuidar --auto'" >/dev/null || { erro "Não consegui agendar no Windows."; return 1; }
    cfg_set cuidar_hora "$hm"; ok "$(t "Pronto! Vou cuidar do celular todo dia às %s." "$hm")"; return 0
  fi
  if [[ "$MPT_SO" != android ]]; then   # Linux, Mac e WSL: crontab do sistema
    tem crontab || { erro "Este sistema não tem crontab. Instale o cron e tente de novo."; return 1; }
    { crontab -l 2>/dev/null | grep -v '# mpt-cuidar'; printf '%d %d * * * PATH=%s:/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin %s cuidar --auto >/dev/null 2>&1 # mpt-cuidar\n' "$m" "$h" "$MPT_BASE/bin" "$MPT_BASE/bin/mpt"; } | crontab -
    cfg_set cuidar_hora "$hm"; ok "$(t "Pronto! Vou cuidar do celular todo dia às %s." "$hm")"; return 0
  fi
  precisa crontab cronie || return 1
  tem sv-enable || pkg_instalar termux-services >/dev/null 2>&1
  local linha; linha="$(printf '%d %d * * * PATH=%s/bin:/system/bin %s/bin/mpt cuidar --auto >/dev/null 2>&1 # mpt-cuidar' "$m" "$h" "${PREFIX}" "${PREFIX}")"
  { crontab -l 2>/dev/null | grep -v '# mpt-cuidar'; echo "$linha"; } | crontab -
  tem sv-enable && sv-enable crond >/dev/null 2>&1
  cfg_set cuidar_hora "$(printf '%02d:%02d' "$h" "$m")"
  ok "$(t "Pronto! Vou cuidar do celular todo dia às %s." "$(printf '%02d:%02d' "$h" "$m")")"
  info "Se for a primeira vez, feche e abra o Termux para o agendador ligar."
  info "Dica: em Configurações > Apps > Termux > Bateria, escolha 'Sem restrições'."
}

_cuidar_desagendar() {
  [[ "$MPT_SO" == windows ]] && schtasks.exe //Delete //F //TN "MollyPeka cuidar" >/dev/null 2>&1
  tem crontab && { crontab -l 2>/dev/null | grep -v '# mpt-cuidar' | crontab -; }
  cfg_set cuidar_hora ""
  ok "Manutenção diária desligada."
}

_cuidar_config() {
  titulo "Manutenção da Molly"
  local b p h
  b="$(cfg_get cuidar_backup 2>/dev/null)"; p="$(cfg_get cuidar_pacotes 2>/dev/null)"; h="$(cfg_get cuidar_hora 2>/dev/null)"
  printf '  %-28s %s\n' "$(_tr "Horário diário:")" "${h:-$(_tr "desligado")}"
  printf '  %-28s %s\n' "$(_tr "Backup automático no GitHub:")" "$(_tr "${b:-nao}")"
  printf '  %-28s %s\n' "$(_tr "Atualizar pacotes sozinha:")" "$(_tr "${p:-nao}")"
  echo
  if confirma "Fazer backup automático dos projetos no GitHub?"; then cfg_set cuidar_backup sim; else cfg_set cuidar_backup nao; fi
  if confirma "Atualizar os pacotes do Termux sozinha?"; then cfg_set cuidar_pacotes sim; else cfg_set cuidar_pacotes nao; fi
  ok "Configuração salva."
}

principal() {
  case "${1:-}" in
    --auto|auto)                         AUTO=1; _cuidar_rodar ;;
    agendar|schedule|programar)          _cuidar_agendar "${2:-08:00}" ;;
    desagendar|unschedule|desprogramar)  _cuidar_desagendar ;;
    config|configurar)                   _cuidar_config ;;
    "")                                  _cuidar_rodar ;;
    *) echo "$(_tr "Uso: mpt cuidar [agendar 08:00 | desagendar | config]")" ;;
  esac
}
