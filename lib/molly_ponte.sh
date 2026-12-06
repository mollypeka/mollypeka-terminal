# Ponte entre o app da Molly (Android) e o Termux.
# O app manda pedidos com o RUN_COMMAND do Termux:  mpt molly --json "pedido"
# Um servidor (mpt molly servidor) mantém o Claude aberto para responder rápido.
# Depende de: molly.sh

MOLLY_FIFO="$MOLLY_DIR/entrada"
MOLLY_SRV_PID="$MOLLY_DIR/servidor.pid"

molly_servidor_ativo() {
  local p; p="$(cat "$MOLLY_SRV_PID" 2>/dev/null)"
  [[ -n "$p" && -p "$MOLLY_FIFO" ]] && kill -0 "$p" 2>/dev/null
}

# roda comandos sem interação e devolve a saída (para o app)
_molly_rodar_json() {  # recebe os comandos em MOLLY_CMDS; devolve JSON {ok, saida}
  local c saida="" cod=0 tudo_ok=true
  for c in "${MOLLY_CMDS[@]}"; do
    if molly_perigoso "$c"; then
      jq -n --arg c "$c" '{ok:false, saida:("Bloqueado: " + $c)}'; return
    fi
  done
  for c in "${MOLLY_CMDS[@]}"; do
    saida+="\$ $c"$'\n'"$(timeout 60 bash -c "$c" 2>&1)"$'\n'; cod=$?
    (( cod != 0 )) && { tudo_ok=false; break; }
  done
  molly_historico_add "Resultado" "$([[ $tudo_ok == true ]] && echo ok || echo falhou): ${MOLLY_CMDS[*]}"
  jq -n --arg s "$(printf '%s' "$saida" | tail -c 3000)" --argjson ok "$tudo_ok" '{ok:$ok, saida:$s}'
}

# resume a saída dos comandos numa frase falada (usa a sessão, se houver)
_molly_resumir() {  # $1 = saída
  local r
  molly_sessao_ativa || return 0
  r="$(molly_sessao_perguntar "Os comandos rodaram. Saída: $(printf '%s' "$1" | tail -c 1500)
Responda só o JSON com a fala resumindo o resultado em 1 frase, comandos [] e lembrar [].")" || return 0
  r="{${r#*\{}"; r="${r%\}*}}"
  jq -r '.fala // empty' <<<"$r" 2>/dev/null
}

# responde um pedido em JSON: {fala, expressao, comandos, explicacao, precisa_confirmar, id, resultado}
molly_json_responder() {
  local pedido="$1" id="${2:-$(date +%s%N)}"
  molly_historico_add "$(cfg_get nome 2>/dev/null || echo Usuário)" "$pedido"
  if ! molly_pensar "$pedido"; then
    jq -n --arg e "$(grep -v 'proot warning' "$MOLLY_DIR/erro.log" 2>/dev/null | tail -n 2)" \
      '{fala:"Não consegui pensar agora.", expressao:"triste", comandos:[], erro:$e}'
    return
  fi
  molly_historico_add "Molly" "$MOLLY_FALA"
  local cmds; cmds="$(printf '%s\n' "${MOLLY_CMDS[@]}" | jq -R . | jq -s 'map(select(length>0))')"
  local base; base="$(jq -n --arg f "$MOLLY_FALA" --arg e "$MOLLY_EXPR" --arg x "$MOLLY_EXPLICA" --argjson c "$cmds" --arg id "$id" \
    '{fala:$f, expressao:$e, explicacao:$x, comandos:$c, id:$id}')"
  if (( ${#MOLLY_CMDS[@]} == 0 )); then
    jq '. + {precisa_confirmar:false}' <<<"$base"; return
  fi
  local c; for c in "${MOLLY_CMDS[@]}"; do
    molly_perigoso "$c" && { jq --arg c "$c" '. + {precisa_confirmar:false, comandos:[], fala:("Eu bloqueei um comando perigoso: " + $c), expressao:"triste"}' <<<"$base"; return; }
  done
  if molly_precisa_confirmar; then
    printf '%s\n' "${MOLLY_CMDS[@]}" > "$MOLLY_DIR/pendente-$id"
    jq '. + {precisa_confirmar:true}' <<<"$base"; return
  fi
  local res resumo; res="$(_molly_rodar_json)"
  resumo="$(_molly_resumir "$(jq -r .saida <<<"$res")")"
  jq --argjson r "$res" --arg s "$resumo" '. + {precisa_confirmar:false, resultado:$r} + (if $s != "" then {resumo:$s} else {} end)' <<<"$base"
}

molly_json_confirmar() {  # $1 = id; $2 = sim|nao
  local id="$1" arq="$MOLLY_DIR/pendente-$1"
  [[ "$id" =~ ^[0-9]+$ && -f "$arq" ]] || { jq -n '{ok:false, fala:"Esse pedido já expirou."}'; return; }
  mapfile -t MOLLY_CMDS < "$arq"; rm -f "$arq"
  if [[ "${2:-sim}" != sim ]]; then
    molly_historico_add "Molly" "(usuário não deixou rodar: ${MOLLY_CMDS[*]})"
    jq -n '{ok:true, fala:"Tudo bem, não rodei nada.", expressao:"normal"}'; return
  fi
  local res resumo; res="$(_molly_rodar_json)"
  resumo="$(_molly_resumir "$(jq -r .saida <<<"$res")")"
  jq --arg s "$resumo" '. + {expressao:(if .ok then "feliz" else "triste" end)} + (if $s != "" then {fala:$s} else {fala:(if .ok then "Pronto!" else "Deu erro." end)} end)' <<<"$res"
}

# ---------- servidor: mantém o Claude aberto e atende pedidos pelo FIFO ----------
molly_servidor() {
  if molly_servidor_ativo; then echo "já está rodando"; return 0; fi
  rm -f "$MOLLY_FIFO"; mkfifo "$MOLLY_FIFO" || return 1
  echo $$ > "$MOLLY_SRV_PID"
  trap 'molly_sessao_fechar; rm -f "$MOLLY_FIFO" "$MOLLY_SRV_PID"; exit 0' INT TERM EXIT
  molly_sessao_iniciar >/dev/null 2>&1
  local linha tipo id
  while true; do
    IFS= read -r linha < "$MOLLY_FIFO" || continue
    tipo="$(jq -r '.tipo // empty' <<<"$linha" 2>/dev/null)"; id="$(jq -r '.id // empty' <<<"$linha" 2>/dev/null)"
    [[ "$id" =~ ^[0-9]+$ ]] || continue
    molly_sessao_ativa || molly_sessao_iniciar >/dev/null 2>&1
    case "$tipo" in
      pedido)    molly_json_responder "$(jq -r .pedido <<<"$linha")" "$id" > "$MOLLY_DIR/resp-$id.tmp" ;;
      confirmar) molly_json_confirmar "$(jq -r .alvo <<<"$linha")" "$(jq -r '.resposta // "sim"' <<<"$linha")" > "$MOLLY_DIR/resp-$id.tmp" ;;
      parar)     echo '{"ok":true}' > "$MOLLY_DIR/resp-$id.tmp"; mv "$MOLLY_DIR/resp-$id.tmp" "$MOLLY_DIR/resp-$id.json"; break ;;
      *)         echo '{"ok":false}' > "$MOLLY_DIR/resp-$id.tmp" ;;
    esac
    mv "$MOLLY_DIR/resp-$id.tmp" "$MOLLY_DIR/resp-$id.json"
  done
}

# cliente: manda para o servidor (rápido) ou responde direto (mais lento)
molly_cliente() {  # molly_cliente '<json do pedido sem id>'
  local id; id="$(date +%s%N)"
  if molly_servidor_ativo; then
    jq -c --arg id "$id" '. + {id:$id}' <<<"$1" > "$MOLLY_FIFO"
    local i; for (( i=0; i<1800; i++ )); do
      [[ -f "$MOLLY_DIR/resp-$id.json" ]] && { cat "$MOLLY_DIR/resp-$id.json"; rm -f "$MOLLY_DIR/resp-$id.json"; return 0; }
      sleep 0.1
    done
    jq -n '{fala:"Demorei demais para responder.", expressao:"triste", comandos:[]}'; return 1
  fi
  case "$(jq -r .tipo <<<"$1")" in
    pedido)    molly_json_responder "$(jq -r .pedido <<<"$1")" "$id" ;;
    confirmar) molly_json_confirmar "$(jq -r .alvo <<<"$1")" "$(jq -r '.resposta // "sim"' <<<"$1")" ;;
  esac
}
