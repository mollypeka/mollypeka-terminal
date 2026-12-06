# mpt novidades  -> o que mudou nas últimas versões
source "$MPT_RAIZ/comandos/atualizar.sh"

principal() {
  local arq="$MPT_RAIZ/CHANGELOG.md"
  [[ -f "$arq" ]] || { aviso "Sem lista de novidades nesta instalação."; return 0; }
  mostrar_novidades "$arq" "0.0.0" | head -40
}
