# mpt ideias          -> lista as sugestões da comunidade (issues do GitHub)
# mpt ideias <numero> -> mostra uma ideia inteira
# mpt ideias nova     -> manda uma ideia (mesmo que mpt sugestao)
source "$MPT_RAIZ/lib/tela.sh"

principal() {
  precisa curl || return 1; precisa jq || return 1
  local api="https://api.github.com/repos/$MPT_REPO/issues"

  if [[ "${1:-}" =~ ^(nova|new|nueva)$ ]]; then
    shift; source "$MPT_RAIZ/comandos/sugestao.sh"; principal "$@"; return
  fi

  if [[ "${1:-}" =~ ^[0-9]+$ ]]; then
    local j; j="$(curl -fs --max-time 15 "$api/$1")" || { erro "$(t "Não achei a ideia #%s." "$1")"; return 1; }
    titulo "$(t "#%s %s" "$1" "$(jq -r .title <<<"$j")")"
    printf "  %spor %s · %s · %s comentários%s\n\n" "$CINZA" "$(jq -r .user.login <<<"$j")" \
      "$(jq -r '.state | if .=="open" then "aberta" else "feita/fechada" end' <<<"$j")" "$(jq -r .comments <<<"$j")" "$R"
    jq -r '.body // "(sem descrição)"' <<<"$j" | sed 's/^/  /'
    echo; info "$(t "Comentar ou votar 👍: %s" "$(jq -r .html_url <<<"$j")")"
    return 0
  fi

  titulo "Ideias da comunidade"
  local lista
  lista="$(curl -fs --max-time 15 "$api?state=open&per_page=30")" || {
    erro "Não consegui buscar as ideias (sem internet ou repositório ainda não publicado)."; return 1; }
  lista="$(jq '[.[] | select(.pull_request | not)] | sort_by(-(.reactions["+1"] // 0)) | .[:15]' <<<"$lista")"
  if [[ "$(jq 'length' <<<"$lista")" == "0" ]]; then
    printf "  %s\n" "$(t "Nenhuma ideia aberta. Mande a primeira: %s" "mpt $(c ideias) nova \"...\"")"; return 0
  fi
  jq -r '.[] | "\(.number)\t\(.reactions["+1"] // 0)\t\(.title)"' <<<"$lista" |
    while IFS=$'\t' read -r n votos t; do
      printf "  %s#%-4s%s %s👍%-3s%s %s\n" "$ROSA" "$n" "$R" "$AMARELO" "$votos" "$R" "${t#Sugestão: }"
    done
  echo
  printf "  %s%s%s\n" "$CINZA" "$(t "Ver uma: %s · Nova: %s" "mpt $(c ideias) <n>" "mpt $(c ideias) nova \"...\"")" "$R"
}
