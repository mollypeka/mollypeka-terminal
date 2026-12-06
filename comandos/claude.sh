# mpt claude  -> abre o Claude Code (o mesmo do PC), logado na conta Claude de quem usa.
# O Claude Code oficial não roda direto no Android (precisa de glibc), então ele roda
# dentro de um Ubuntu leve (proot-distro). A pasta do Termux é compartilhada com ele.
#
#   mpt claude              abre o Claude Code na pasta atual
#   mpt claude instalar     instala (primeira vez)
#   mpt claude atualizar    atualiza o Claude Code
#   mpt claude sair-conta   desconecta a conta
#   mpt claude -p "pergunta" (e outros argumentos) são repassados ao Claude Code

source "$MPT_RAIZ/lib/claude.sh"

claude_instalar_desktop() {
  # forma oficial: https://code.claude.com/docs/en/setup
  if [[ "$MPT_SO" == windows ]]; then
    info "Baixando o Claude Code oficial (PowerShell)..."
    powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "irm https://claude.ai/install.ps1 | iex" || return 1
  else
    precisa curl || return 1
    info "Baixando o Claude Code oficial..."
    curl -fsSL https://claude.ai/install.sh | bash || return 1
  fi
}

claude_instalar() {
  titulo "Instalando o Claude Code"
  if [[ "$MPT_SO" != android ]]; then
    claude_instalar_desktop || { erro "Falha ao instalar o Claude Code."; return 1; }
    if claude_instalado || [[ "$MPT_SO" == windows ]]; then
      ok "Claude Code instalado!"
      [[ "$MPT_SO" == windows ]] && info "Abra um terminal novo para o comando claude aparecer."
      info "$(t "Agora rode %smpt claude%s e entre com a SUA conta Claude (Pro ou Max)." "${ROSA}" "${R}")"
      return 0
    fi
    erro "Instalou, mas não achei o executável. Me mande o print desta tela."; return 1
  fi
  info "Isso baixa um Ubuntu leve (~150 MB) uma única vez. Use Wi-Fi."
  precisa proot-distro || return 1
  if [[ ! -d "$PREFIX/var/lib/proot-distro/installed-rootfs/$DISTRO" ]]; then
    proot-distro install "$DISTRO" || { erro "Falha ao instalar o Ubuntu."; return 1; }
  fi
  info "Preparando o Ubuntu..."
  proot-distro login "$DISTRO" -- bash -c "apt-get update -qq && apt-get install -y -qq curl git ca-certificates ripgrep >/dev/null" \
    || { erro "Falha ao preparar o Ubuntu."; return 1; }
  info "Baixando o Claude Code oficial..."
  claude_dentro "curl -fsSL https://claude.ai/install.sh | bash" || { erro "Falha ao instalar o Claude Code."; return 1; }
  if claude_instalado; then
    ok "Claude Code instalado!"
    info "$(t "Agora rode %smpt claude%s e entre com a SUA conta Claude (Pro ou Max)." "${ROSA}" "${R}")"
  else
    erro "Instalou, mas não achei o executável. Me mande o print desta tela."
    return 1
  fi
}

principal() {
  case "${1:-}" in
    instalar|install)   claude_instalar; return ;;
    atualizar|update|actualizar)  claude_instalado || { claude_instalar; return; }; claude_dentro "claude update"; return ;;
    sair-conta|logout|cerrar-sesion) claude_dentro "claude /logout || rm -f \"\$HOME/.claude/.credentials.json\""; ok "Conta desconectada."; return ;;
  esac

  if ! claude_instalado; then
    aviso "O Claude Code ainda não está instalado."
    confirma "Instalar agora?" || return 0
    claude_instalar || return 1
  fi

  local args="" a
  for a in "$@"; do args+=" $(printf '%q' "$a")"; done
  claude_dentro "claude$args"
}
