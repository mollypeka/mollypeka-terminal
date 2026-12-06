principal() {
  precisa git || return 1
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { erro "Esta pasta não é um projeto Git."; return 1; }
  info "Baixando novidades..."
  git pull --rebase && ok "Atualizado."
}
