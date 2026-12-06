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
    echo "  Uso: mpt instalar <linguagem> [versao]"
    echo "  Exemplos: mpt instalar node | mpt instalar python 3.11 | mpt instalar java 17"
    echo "  Prontas: node python java go rust c php ruby kotlin lua"
    return 0
  fi

  # Java tem versões prontas no Termux
  if [[ "$ling" =~ ^(java|jdk)$ && -n "$versao" ]]; then
    info "Instalando Java $versao..."
    pkg_instalar "openjdk-$versao" && ok "Java $versao instalado." && return 0
    aviso "O Termux não tem o Java $versao pronto. Tente 17 ou 21."; return 1
  fi
  if [[ "$ling" =~ ^(node|nodejs|js)$ && "$versao" == "lts" ]]; then
    pkg_instalar nodejs-lts && ok "Node LTS instalado."; return
  fi

  if [[ -z "$versao" ]]; then
    local p; p="$(pacote_termux "$ling")"
    info "Instalando $ling (pacote $p)..."
    if pkg_instalar "$p"; then ok "$ling instalado."
    else erro "Não consegui instalar $ling. Confira o nome com: pkg search $ling"; return 1; fi
    return 0
  fi

  # Versão específica: mise
  if ! tem mise; then
    info "Instalando o gerenciador de versões (mise)..."
    pkg_instalar mise || { erro "Não consegui instalar o mise."; return 1; }
  fi
  local m; m="$(nome_mise "$ling")"
  info "Instalando $m $versao com o mise (pode demorar se precisar compilar)..."
  if mise use -g "$m@$versao"; then
    ok "$m $versao instalado e ativado."
    info "Abra uma nova sessão (ou digite ${ROSA}exec bash${R}) para usar."
  else
    erro "Essa versão não funcionou no Android. Tente outra ou sem versão: mpt instalar $ling"
    return 1
  fi
}
