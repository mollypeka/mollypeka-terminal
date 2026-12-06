# Extensões: pastas em ~/.mpt/ext/<nome> com um executável "run".
# Depois de instalada, a extensão vira comando: mpt <nome>
EXT_DIR="$MPT_HOME/ext"
INDICE="$MPT_RAIZ/extensoes/indice.txt"

principal() {
  local acao="${1:-lista}"; shift 2>/dev/null || true
  case "$acao" in
    lista|ls)        ext_lista ;;
    instalar|i)      ext_instalar "$@" ;;
    remover|rm)      ext_remover "$@" ;;
    criar|nova)      ext_criar "$@" ;;
    loja|disponiveis) ext_loja ;;
    *) echo "Uso: mpt ext [lista|loja|instalar <nome|url>|remover <nome>|criar <nome>]"; return 1 ;;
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
  [[ $achou -eq 0 ]] && echo "  Nenhuma ainda. Veja: mpt ext loja"
  return 0
}

ext_loja() {
  titulo "Extensões disponíveis"
  if [[ ! -s "$INDICE" ]] || ! grep -qv '^#' "$INDICE"; then
    echo "  A loja ainda está vazia. Crie a sua: mpt ext criar <nome>"; return 0
  fi
  grep -v '^#' "$INDICE" | while IFS='|' read -r n url desc; do
    [[ -z "$n" ]] && continue
    printf "  %s%-14s%s %s\n" "$ROSA" "$n" "$R" "$desc"
  done
}

ext_instalar() {
  local alvo="${1:-}" url nome
  [[ -z "$alvo" ]] && { echo "Uso: mpt ext instalar <nome-da-loja | url-git>"; return 1; }
  precisa git || return 1
  if [[ "$alvo" == http* || "$alvo" == git@* ]]; then
    url="$alvo"; nome="$(basename "$alvo" .git)"; nome="${nome#mpt-}"
  else
    url="$(grep -v '^#' "$INDICE" 2>/dev/null | awk -F'|' -v n="$alvo" '$1==n {print $2}')"
    nome="$alvo"
    [[ -z "$url" ]] && { erro "Não achei '$alvo' na loja. Veja: mpt ext loja"; return 1; }
  fi
  [[ "$nome" =~ ^[a-z0-9-]+$ ]] || { erro "Nome de extensão inválido: $nome"; return 1; }
  [[ -f "$MPT_RAIZ/comandos/$nome.sh" ]] && { erro "'$nome' já é um comando do mpt."; return 1; }

  aviso "Extensões rodam código no seu celular. Só instale de quem você confia."
  confirma "Instalar '$nome' de $url?" || return 0
  rm -rf "${EXT_DIR:?}/$nome"
  git clone -q --depth 1 "$url" "$EXT_DIR/$nome" || { erro "Falha ao baixar."; return 1; }
  if [[ ! -f "$EXT_DIR/$nome/run" ]]; then
    erro "Essa extensão não tem o arquivo 'run'."; rm -rf "${EXT_DIR:?}/$nome"; return 1
  fi
  chmod +x "$EXT_DIR/$nome/run"
  ok "Instalada! Use: mpt $nome"
}

ext_remover() {
  local nome="${1:-}"
  [[ "$nome" =~ ^[a-z0-9-]+$ && -d "$EXT_DIR/$nome" ]] || { erro "Extensão não encontrada."; return 1; }
  confirma "Remover a extensão '$nome'?" || return 0
  rm -rf "${EXT_DIR:?}/$nome" && ok "Removida."
}

ext_criar() {
  local nome="${1:-}"
  [[ "$nome" =~ ^[a-z0-9-]+$ ]] || { echo "Uso: mpt ext criar <nome> (letras minúsculas, números e -)"; return 1; }
  [[ -f "$MPT_RAIZ/comandos/$nome.sh" ]] && { erro "'$nome' já é um comando do mpt."; return 1; }
  [[ -e "$EXT_DIR/$nome" ]] && { erro "Já existe."; return 1; }
  mkdir -p "$EXT_DIR/$nome"
  cat > "$EXT_DIR/$nome/run" <<'EOF'
#!/usr/bin/env bash
# Sua extensão do MollyPeka Terminal. Tudo depois de "mpt <nome>" chega em "$@".
echo "Olá! Esta é a extensão $(basename "$(dirname "$0")"). Argumentos: $*"
EOF
  chmod +x "$EXT_DIR/$nome/run"
  echo "Minha extensão" > "$EXT_DIR/$nome/descricao"
  ok "Criada em $EXT_DIR/$nome"
  info "Edite o arquivo 'run' e use: ${ROSA}mpt $nome${R}"
}
