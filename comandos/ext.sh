# Extensões: pastas em ~/.mpt/ext/<nome> com um executável "run".
# Depois de instalada, a extensão vira comando: mpt <nome>
EXT_DIR="$MPT_HOME/ext"
INDICE="$MPT_RAIZ/extensoes/indice.txt"

principal() {
  local acao="${1:-lista}"; shift 2>/dev/null || true
  case "$acao" in
    lista|list|ls)        ext_lista ;;
    instalar|install|i)      ext_instalar "$@" ;;
    remover|remove|eliminar|rm)      ext_remover "$@" ;;
    criar|create|crear|nova|new|nueva)      ext_criar "$@" ;;
    loja|store|tienda|disponiveis) ext_loja ;;
    *) echo "$(_tr "Uso: mpt ext [lista|loja|instalar <nome|url>|remover <nome>|criar <nome>]")"; return 1 ;;
  esac
}

ext_lista() {
  titulo "Extensões instaladas"
  local d achou=0
  for d in "$EXT_DIR"/*/; do
    [[ -x "$d/run" ]] || continue
    achou=1
    local n; n="$(basename "$d")"
    local desc=""; [[ -f "$d/descricao" ]] && desc="$(head -1 "$d/descricao")"
    printf "  %smpt %-14s%s %s\n" "$ROSA" "$n" "$R" "$desc"
  done
  [[ $achou -eq 0 ]] && echo "$(_tr "  Nenhuma ainda. Veja: mpt ext loja")"
  return 0
}

ext_loja() {
  titulo "Extensões disponíveis"
  if [[ ! -s "$INDICE" ]] || ! grep -qv '^#' "$INDICE"; then
    echo "$(_tr "  A loja ainda está vazia. Crie a sua: mpt ext criar <nome>")"; return 0
  fi
  grep -v '^#' "$INDICE" | while IFS='|' read -r n url desc; do
    [[ -z "$n" ]] && continue
    printf "  %s%-14s%s %s\n" "$ROSA" "$n" "$R" "$desc"
  done
}

ext_instalar() {
  local alvo="${1:-}" url nome
  [[ -z "$alvo" ]] && { echo "$(_tr "Uso: mpt ext instalar <nome-da-loja | url-git>")"; return 1; }
  precisa git || return 1
  if [[ "$alvo" == http* || "$alvo" == git@* ]]; then
    url="$alvo"; nome="$(basename "$alvo" .git)"; nome="${nome#mpt-}"
  else
    url="$(grep -v '^#' "$INDICE" 2>/dev/null | awk -F'|' -v n="$alvo" '$1==n {print $2}')"
    nome="$alvo"
    [[ -z "$url" ]] && { erro "$(t "Não achei '%s' na loja. Veja: mpt ext loja" "$alvo")"; return 1; }
  fi
  [[ "$nome" =~ ^[a-z0-9-]+$ ]] || { erro "$(t "Nome de extensão inválido: %s" "$nome")"; return 1; }
  [[ -f "$MPT_RAIZ/comandos/$nome.sh" ]] && { erro "$(t "'%s' já é um comando do mpt." "$nome")"; return 1; }

  aviso "Extensões rodam código no seu celular. Só instale de quem você confia."
  confirma "$(t "Instalar '%s' de %s?" "$nome" "$url")" || return 0
  rm -rf "${EXT_DIR:?}/$nome"
  GIT_TERMINAL_PROMPT=0 git clone -q --depth 1 "$url" "$EXT_DIR/$nome" || { erro "Falha ao baixar."; return 1; }
  if [[ ! -f "$EXT_DIR/$nome/run" ]]; then
    erro "Essa extensão não tem o arquivo 'run'."; rm -rf "${EXT_DIR:?}/$nome"; return 1
  fi
  chmod +x "$EXT_DIR/$nome/run"
  ok "$(t "Instalada! Use: mpt %s" "$nome")"
}

ext_remover() {
  local nome="${1:-}"
  [[ "$nome" =~ ^[a-z0-9-]+$ && -d "$EXT_DIR/$nome" ]] || { erro "Extensão não encontrada."; return 1; }
  confirma "$(t "Remover a extensão '%s'?" "$nome")" || return 0
  rm -rf "${EXT_DIR:?}/$nome" && ok "Removida."
}

ext_criar() {
  local nome="${1:-}"
  [[ "$nome" =~ ^[a-z0-9-]+$ ]] || { echo "$(_tr "Uso: mpt ext criar <nome> (letras minúsculas, números e -)")"; return 1; }
  [[ -f "$MPT_RAIZ/comandos/$nome.sh" ]] && { erro "$(t "'%s' já é um comando do mpt." "$nome")"; return 1; }
  [[ -e "$EXT_DIR/$nome" ]] && { erro "Já existe."; return 1; }
  mkdir -p "$EXT_DIR/$nome"
  local saud='Olá! Esta é a extensão'; case "$MPT_IDIOMA" in en) saud='Hi! This is the extension';; es) saud='¡Hola! Esta es la extensión';; esac
  cat > "$EXT_DIR/$nome/run" <<EOF
#!/usr/bin/env bash
# MollyPeka Terminal extension. Everything after "mpt <name>" arrives in "\$@".
echo "$saud \$(basename "\$(dirname "\$0")"): \$*"
EOF
  chmod +x "$EXT_DIR/$nome/run"
  echo "$(_tr "Minha extensão")" > "$EXT_DIR/$nome/descricao"
  ok "$(t "Criada em %s/%s" "$EXT_DIR" "$nome")"
  info "$(t "Edite o arquivo 'run' e use: %smpt %s%s" "${ROSA}" "$nome" "${R}")"
}
