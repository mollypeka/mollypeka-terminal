# mpt conectar <url>  -> liga a pasta a um repositório remoto
principal() {
  local url="${1:-}"
  [[ -z "$url" ]] && { echo "$(_tr "Uso: mpt conectar https://github.com/usuario/repositorio.git")"; return 1; }
  precisa git || return 1
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || git init -q
  if git remote get-url origin >/dev/null 2>&1; then
    git remote set-url origin "$url"
  else
    git remote add origin "$url"
  fi
  ok "$(t "Ligado a %s" "$url")"
  info "Na primeira vez o GitHub pede usuário e um token (não a senha)."
  info "Crie o token em: github.com > Settings > Developer settings > Personal access tokens"
}
