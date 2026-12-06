# mpt sugestao "texto"  -> manda ideia/bug para o projeto (vira uma issue no GitHub,
# que o Claude revisa todo dia para melhorar o pacote)
source "$MPT_RAIZ/lib/tela.sh"
REPO="$MPT_REPO"

principal() {
  local texto="$*"
  if [[ -z "$texto" ]]; then
    read -rp "${ROSA}?${R} Escreva sua ideia ou o problema: " texto
  fi
  [[ -z "$texto" ]] && { aviso "Nada escrito."; return 1; }
  precisa jq || return 1
  local titulo_i corpo url
  titulo_i="Sugestão: ${texto:0:60}"
  corpo="$texto"$'\n\n---\nmpt '"$MPT_VERSAO"' | '"$(uname -m)"' | Android '"$(getprop ro.build.version.release 2>/dev/null || echo "$(_tr '?')")"
  url="https://github.com/$REPO/issues/new?title=$(jq -rn --arg s "$titulo_i" '$s|@uri')&body=$(jq -rn --arg s "$corpo" '$s|@uri')"
  if tem termux-open-url; then
    termux-open-url "$url"
    ok "Abri o GitHub no navegador. É só tocar em 'Submit new issue'."
  else
    info "Abra este link para enviar:"; echo "$url"
  fi
}
