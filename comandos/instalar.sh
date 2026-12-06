# mpt instalar <linguagem> [versao]
# Sem versão: usa o pacote do Termux (mais rápido e estável).
# Com versão: usa o "mise", gerenciador de versões de qualquer linguagem.

pacote_termux() {
  case "$1" in
    node|nodejs|js)   echo nodejs ;;
    python|py)        echo python ;;
    java|jdk)         echo openjdk-21 ;;
    go|golang)        echo golang ;;
    rust|cargo)       echo rust ;;
    c|cpp|c++|clang)  echo clang ;;
    php)              echo php ;;
    ruby|rb)          echo ruby ;;
    kotlin|kt)        echo kotlin ;;
    lua)              echo lua54 ;;
    git)              echo git ;;
    *)                echo "$1" ;;
  esac
}

nome_mise() {
  case "$1" in
    node|nodejs|js) echo node ;;
    py)             echo python ;;
    golang)         echo go ;;
    rb)             echo ruby ;;
    *)              echo "$1" ;;
  esac
}

principal() {
  local ling="${1:-}" versao="${2:-}"
  if [[ -z "$ling" ]]; then
    titulo "Instalar linguagem"
    echo "$(_tr "  Uso: mpt instalar <linguagem> [versao]")"
    echo "$(_tr "  Exemplos: mpt instalar node | mpt instalar python 3.11 | mpt instalar java 17")"
    echo "$(_tr "  Prontas: node python java go rust c php ruby kotlin lua")"
    return 0
  fi

  # Java tem versões prontas no Termux
  if [[ "$ling" =~ ^(java|jdk)$ && -n "$versao" ]]; then
    info "$(t "Instalando Java %s..." "$versao")"
    pkg_instalar "openjdk-$versao" && ok "$(t "Java %s instalado." "$versao")" && return 0
    aviso "$(t "O Termux não tem o Java %s pronto. Tente 17 ou 21." "$versao")"; return 1
  fi
  if [[ "$ling" =~ ^(node|nodejs|js)$ && "$versao" == "lts" ]]; then
    pkg_instalar nodejs-lts && ok "Node LTS instalado."; return
  fi

  if [[ -z "$versao" ]]; then
    local p; p="$(pacote_termux "$ling")"
    info "$(t "Instalando %s (pacote %s)..." "$ling" "$p")"
    if pkg_instalar "$p"; then ok "$(t "%s instalado." "$ling")"
    else erro "$(t "Não consegui instalar %s. Confira o nome com: pkg search %s" "$ling" "$ling")"; return 1; fi
    return 0
  fi

  # Versão específica: mise
  if ! tem mise; then
    info "Instalando o gerenciador de versões (mise)..."
    pkg_instalar mise || { erro "Não consegui instalar o mise."; return 1; }
  fi
  local m; m="$(nome_mise "$ling")"
  info "$(t "Instalando %s %s com o mise (pode demorar se precisar compilar)..." "$m" "$versao")"
  if mise use -g "$m@$versao"; then
    ok "$(t "%s %s instalado e ativado." "$m" "$versao")"
    info "$(t "Abra uma nova sessão (ou digite %sexec bash%s) para usar." "${ROSA}" "${R}")"
  else
    erro "$(t "Essa versão não funcionou no Android. Tente outra ou sem versão: mpt instalar %s" "$ling")"
    return 1
  fi
}
