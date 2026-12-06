principal() {
  source "$MPT_RAIZ/lib/tela.sh"; tela_mostrar
  # linha "<comando-interno>" "<argumentos>" "<descrição em português>"
  linha() {
    local cmd="mpt $(c "$1")${2:+ $2}"
    printf "  %s%-26s%s %s\n" "$ROSA" "$cmd" "$R" "$(_tr "$3")"
  }

  titulo "Linguagens"
  linha instalar "node 20"        "instala uma linguagem (versão opcional)"
  linha remover  "python"         "remove uma linguagem"
  linha versoes  ""               "mostra o que está instalado"

  titulo "Projetos e Git"
  linha novo     "site $(_tr loja)" "cria projeto (site, node, python, vazio)"
  linha salvar   "\"msg\""          "add + commit + push de uma vez"
  linha puxar    ""               "baixa as novidades do GitHub"
  linha conectar "<url>"          "liga a pasta a um repositório do GitHub"

  titulo "Molly"
  linha molly    ""               "conversa com a Molly, sua assistente"
  linha molly    "\"...\""          "pede algo para a Molly fazer"
  linha molly    "$(_tr sempre)"    "Molly sempre ligada (chame pelo nome)"
  linha molly    "$(_tr ouvir)"     "fala com ela pelo microfone"
  linha molly    "$(_tr liberdade) 2" "quanto ela pode fazer sozinha (1-3)"
  linha molly    "$(_tr modelo)"    "rápido, normal ou esperto"
  linha molly    "$(_tr cerebro)"   "Claude ou IAs gratuitas (OmniRoute)"
  linha molly    "$(_tr microfone)" "testa e conserta o microfone"
  linha molly    "$(_tr memoria)"   "o que ela já aprendeu"
  linha cuidar   ""               "a Molly confere e conserta o celular"
  linha cuidar   "$(_tr agendar) 08:00" "manutenção todo dia nesse horário"
  linha molly    "$(_tr atalho)"    "atalho dela na tela inicial"
  linha app      ""               "prepara o Termux para o app da Molly"

  titulo "Claude"
  linha claude   ""               "abre o Claude Code com a SUA conta"
  linha claude   "$(_tr instalar)" "instala o Claude Code (1ª vez)"
  linha ia       "\"...\""          "pergunta rápida ao Claude"
  linha chat     ""               "conversa com o Claude no terminal"
  linha rodar    "<cmd>"          "roda e, se der erro, o Claude explica"
  printf "  %s%-26s%s %s\n" "$ROSA" "cmd 2>&1 | mpt $(c ia)" "$R" "$(_tr "manda a saída de um comando pro Claude")"
  linha chave    ""               "usar chave da API em vez da conta"

  titulo "Comunidade"
  linha atualizar ""              "atualiza o terminal e os pacotes"
  linha novidades ""              "o que mudou nas últimas versões"
  linha ideias   ""               "ideias da comunidade (ver, votar, mandar)"
  linha sugestao "\"...\""          "manda ideia ou bug para o projeto"

  titulo "Visual"
  linha tela     ""               "tela de abertura (completa/simples/desligada)"
  linha nome     "Fabio"          "seu nome na tela de abertura"
  linha tema     ""               "troca as cores"
  linha idioma   "pt|en|es"       "muda o idioma"
  linha ext      ""               "extensões (instalar, criar, remover)"
  linha status   ""               "resumo do sistema"
  echo
  printf "  %s%s%s\n\n" "$CINZA" "$(_tr "Os comandos funcionam em qualquer idioma: mpt install = mpt instalar")" "$R"
}
