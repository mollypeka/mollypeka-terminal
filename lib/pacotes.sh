# Ajudantes para instalar pacotes (Termux usa "pkg")
tem() { command -v "$1" >/dev/null 2>&1; }

pkg_instalar() {
  if tem pkg; then
    pkg install -y "$@"
  elif tem apt-get; then
    apt-get install -y "$@"
  else
    erro "Não achei o gerenciador de pacotes (pkg)."; return 1
  fi
}

pkg_remover() {
  if tem pkg; then pkg uninstall -y "$@"
  elif tem apt-get; then apt-get remove -y "$@"
  else return 1; fi
}

# Garante que um programa existe, instalando o pacote se faltar
precisa() {  # precisa <programa> [pacote]
  tem "$1" && return 0
  info "$(t "Instalando %s..." "${2:-$1}")"
  pkg_instalar "${2:-$1}"
}
