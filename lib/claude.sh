# Conexão com o Claude: usa o Claude Code logado (conta da pessoa) ou, se não tiver, a chave da API
DISTRO=ubuntu

# No Android o Claude Code roda num Ubuntu (proot). Nos outros sistemas roda direto.
claude_instalado() {
  if [[ "${MPT_SO:-android}" != android ]]; then
    tem claude || [[ -x "$HOME/.local/bin/claude" ]]; return
  fi
  tem proot-distro || return 1
  [[ -L "$HOME/.local/bin/claude" || -x "$HOME/.local/bin/claude" ]]
}

# caminho de um arquivo do usuário do jeito que o Claude enxerga (no Android, o HOME vira /root)
claude_caminho() {
  if [[ "${MPT_SO:-android}" == android ]]; then printf '/root%s' "${1#"$HOME"}"; else printf '%s' "$1"; fi
}

claude_dentro() {   # roda um comando onde o Claude Code está, na pasta atual
  if [[ "${MPT_SO:-android}" != android ]]; then
    PATH="$HOME/.local/bin:$PATH" bash -c "$1"; return
  fi
  local rel="${PWD#"$HOME"}"
  [[ "$PWD" == "$HOME"* ]] || rel=""
  proot-distro login "$DISTRO" --termux-home --shared-tmp -- \
    env HOME=/root PATH="/root/.local/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" \
    bash -lc "cd \"/root$rel\" 2>/dev/null || cd /root; $1"
}


MPT_SISTEMA="Você é o Claude, rodando dentro do MollyPeka Terminal ($(mpt_nome_so 2>/dev/null || echo Termux)). \
Responda em português do Brasil, de forma curta e direta. Quando der comandos, use os comandos certos para esse sistema \
e coloque cada comando numa linha própria. Se explicar um erro, diga a causa e a correção."

# claude_chamar '<json array de mensagens>'  -> imprime a resposta em texto
claude_chamar() {
  local chave modelo corpo resp
  printf "\r\033[K" >&2   # limpa o "pensando..."
  chave="${ANTHROPIC_API_KEY:-$(cfg_get chave_api)}"
  if [[ -z "$chave" ]]; then
    erro "O Claude ainda não está ligado."
    info "$(t "Com sua conta Claude: %smpt claude instalar%s  (recomendado)" "${ROSA}" "${R}")"
    info "$(t "Ou com chave da API:  %smpt chave%s" "${ROSA}" "${R}")"
    return 1
  fi
  precisa jq || return 1
  precisa curl || return 1
  modelo="${MPT_MODELO_API:-$(cfg_get modelo)}"; modelo="${modelo:-claude-sonnet-5-5}"
  corpo=$(jq -n --arg m "$modelo" --arg s "$MPT_SISTEMA" --argjson msgs "$1" --arg busca "${MPT_BUSCA:-0}" \
    '{model:$m, max_tokens:2048, system:$s, messages:$msgs}
     + (if $busca == "1" then {tools:[{type:"web_search_20250305", name:"web_search", max_uses:3}]} else {} end)') || return 1

  # A chave vai por arquivo temporário (não aparece na lista de processos)
  resp=$(curl -sS --connect-timeout 15 --max-time 120 https://api.anthropic.com/v1/messages \
    -H @<(printf 'x-api-key: %s\n' "$chave") \
    -H "anthropic-version: 2023-06-01" \
    -H "content-type: application/json" \
    --data-binary @- <<<"$corpo") || { erro "Sem conexão com a internet?"; return 1; }

  if jq -e '.error' <<<"$resp" >/dev/null 2>&1; then
    erro "$(t "Claude respondeu com erro: %s" "$(jq -r '.error.message' <<<"$resp")")"
    return 1
  fi
  jq -r '[.content[]? | select(.type=="text") | .text] | join("")' <<<"$resp"
}

# claude_pergunta "texto"  -> atalho para uma pergunta única
claude_pergunta() {
  if [[ -z "${ANTHROPIC_API_KEY:-}" && -z "$(cfg_get chave_api 2>/dev/null)" ]] && claude_instalado; then
    printf "\r\033[K" >&2
    claude_dentro "claude -p $(printf '%q' "$MPT_SISTEMA"$'\n\n'"$1")"
    return
  fi
  local msgs
  msgs=$(jq -n --arg t "$1" '[{role:"user", content:$t}]')
  claude_chamar "$msgs"
}

# claude_pergunta_bruta "prompt completo"  -> sem o texto de sistema do terminal (a Molly usa o dela)
claude_pergunta_bruta() {
  if [[ -z "${ANTHROPIC_API_KEY:-}" && -z "$(cfg_get chave_api 2>/dev/null)" ]] && claude_instalado; then
    # o pedido vem ANTES das opções; a lista de ferramentas é um valor só, separado por vírgula
    local extra=""
    [[ "${MPT_BUSCA:-0}" == 1 ]] && extra=" --allowedTools WebSearch,WebFetch"
    [[ -n "${MPT_MODELO:-}" ]] && extra+=" --model $MPT_MODELO"
    claude_dentro "claude -p $(printf '%q' "$1")$extra"
    return
  fi
  local MPT_SISTEMA="Siga exatamente as instruções da mensagem do usuário."
  case "${MPT_MODELO:-}" in
    haiku) local MPT_MODELO_API=claude-haiku-5-5 ;; sonnet) local MPT_MODELO_API=claude-sonnet-5-5 ;; opus) local MPT_MODELO_API=claude-opus-5-5 ;;
  esac
  local msgs; msgs=$(jq -n --arg t "$1" '[{role:"user", content:$t}]')
  claude_chamar "$msgs"
}

# ---------- cérebro alternativo: qualquer API compatível com OpenAI (ex.: OmniRoute) ----------
# cfg: cerebro_url (ex.: http://localhost:20128/v1), cerebro_modelo (ex.: auto), cerebro_chave
compat_perguntar() {  # compat_perguntar "instruções do sistema" "mensagem"  -> imprime a resposta
  local url modelo chave corpo resp
  url="$(cfg_get cerebro_url 2>/dev/null)"; modelo="$(cfg_get cerebro_modelo 2>/dev/null)"; chave="$(cfg_get cerebro_chave 2>/dev/null)"
  [[ -z "$url" ]] && { erro "Cérebro alternativo não configurado."; return 1; }
  precisa jq || return 1; precisa curl || return 1
  corpo=$(jq -n --arg m "${modelo:-auto}" --arg s "$1" --arg u "$2" \
    '{model:$m, temperature:0.6, messages:[{role:"system",content:$s},{role:"user",content:$u}]}') || return 1
  resp=$(curl -sS --connect-timeout 5 --max-time 90 "${url%/}/chat/completions" \
    -H @<(printf 'Authorization: Bearer %s\n' "${chave:-sem-chave}") \
    -H "content-type: application/json" --data-binary @- <<<"$corpo") || return 1
  if jq -e '.error' <<<"$resp" >/dev/null 2>&1; then
    erro "$(jq -r '.error.message // .error' <<<"$resp")"; return 1
  fi
  jq -r '.choices[0].message.content // empty' <<<"$resp"
}

compat_online() {  # o servidor do cérebro alternativo está de pé?
  local url; url="$(cfg_get cerebro_url 2>/dev/null)"; [[ -n "$url" ]] || return 1
  curl -s -o /dev/null --connect-timeout 2 --max-time 4 "${url%/}/models"
}
