# mpt omniroute instalar | iniciar | parar | painel | status
# OmniRoute é um projeto de terceiros: confira os termos de cada provedor que você conectar.
source "$MPT_RAIZ/lib/omniroute.sh"

principal() {
  case "${1:-status}" in
    instalar|install)
      titulo "Instalando o OmniRoute"
      info "Projeto de terceiros (não é da Anthropic). Use Wi-Fi: o download é grande."
      precisa node nodejs || return 1
      npm install -g omniroute || { erro "Falhou. Mande o print do erro."; return 1; }
      ok "OmniRoute instalado."
      info "$(t "Agora rode: %s" "${ROSA}mpt omniroute iniciar${R}")" ;;
    iniciar|start)
      info "Ligando o OmniRoute..."
      if mpt_omniroute_iniciar; then
        ok "OmniRoute ligado em http://localhost:20128"
        info "$(t "Abra o painel com %s, conecte provedores e crie uma chave em API Keys." "${ROSA}mpt omniroute painel${R}")"
      else
        erro "Não consegui ligar. Veja o log:"; tail -n 15 "$OMNI_LOG" 2>/dev/null | sed 's/^/  /'; return 1
      fi ;;
    parar|stop)
      local pid; pid="$(cat "$MPT_HOME/omniroute.pid" 2>/dev/null)"
      if [[ -n "$pid" ]] && kill "$pid" 2>/dev/null; then rm -f "$MPT_HOME/omniroute.pid"; ok "OmniRoute desligado."
      else info "Ele já estava desligado."; fi ;;
    painel|dashboard|panel)
      mpt_omniroute_iniciar >/dev/null 2>&1
      if tem termux-open-url; then termux-open-url "http://localhost:20128"; ok "Abri o painel no navegador."
      else info "Abra no navegador: http://localhost:20128"; fi ;;
    status|"")
      titulo "OmniRoute"
      printf '  %-14s %s\n' "$(_tr "Instalado:")" "$(tem omniroute && _tr sim || _tr não)"
      printf '  %-14s %s\n' "$(_tr "Ligado:")" "$(mpt_omniroute_rodando && _tr sim || _tr não)"
      echo
      echo "  mpt omniroute instalar | iniciar | painel | parar"
      echo "  mpt molly cerebro omniroute <chave>" ;;
    *) echo "  mpt omniroute instalar | iniciar | painel | parar | status" ;;
  esac
}
