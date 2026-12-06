principal() {
  source "$MPT_RAIZ/lib/tela.sh"; tela_mostrar
  linha() { printf "  %s%-26s%s %s\n" "$ROSA" "$1" "$R" "$2"; }

  titulo "Linguagens"
  linha "mpt instalar node 20"   "instala uma linguagem (versão opcional)"
  linha "mpt remover python"     "remove uma linguagem"
  linha "mpt versoes"            "mostra o que está instalado"

  titulo "Projetos e Git"
  linha "mpt novo site loja"     "cria projeto (site, node, python, vazio)"
  linha "mpt salvar \"mensagem\""  "add + commit + push de uma vez"
  linha "mpt puxar"              "baixa as novidades do GitHub"
  linha "mpt conectar <url>"     "liga a pasta a um repositório do GitHub"

  titulo "Claude"
  linha "mpt claude"             "abre o Claude Code com a SUA conta"
  linha "mpt claude instalar"    "instala o Claude Code (1ª vez)"
  linha "mpt ia \"pergunta\""      "pergunta rápida ao Claude"
  linha "mpt chat"               "conversa com o Claude no terminal"
  linha "mpt rodar <comando>"    "roda e, se der erro, o Claude explica"
  linha "erro | mpt ia"          "manda a saída de um comando pro Claude"
  linha "mpt chave"              "usar chave da API em vez da conta"

  titulo "Terminal"
  linha "mpt ext lista"          "extensões (instalar, criar, remover)"
  linha "mpt status"             "resumo do sistema"
  linha "mpt atualizar"          "atualiza o terminal e os pacotes"
  linha "mpt novidades"          "o que mudou nas últimas versões"
  linha "mpt ideias"             "ideias da comunidade (ver, votar, mandar)"
  linha "mpt sugestao \"ideia\""   "manda ideia ou bug para o projeto"

  titulo "Visual"
  linha "mpt tela"               "tela de abertura (completa/simples/desligada)"
  linha "mpt nome Fabio"         "seu nome na tela de abertura"
  linha "mpt tema"               "troca as cores"
  echo
  printf "  %sAtalhos: i=instalar  s=salvar  p=puxar  c=chat  r=rodar%s\n\n" "$CINZA" "$R"
}
