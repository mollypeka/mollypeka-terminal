# mpt salvar ["mensagem"]  -> add + commit + push
principal() {
  precisa git || return 1
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || { erro "Esta pasta não é um projeto Git. Use: mpt novo ..."; return 1; }

  local msg="${*:-Atualização $(date '+%d/%m/%Y %H:%M')}"
  git add -A
  if git diff --cached --quiet; then
    info "Nada novo para salvar."
  else
    git commit -qm "$msg" && ok "$(t "Salvo: %s" "$msg")"
  fi

  if git remote get-url origin >/dev/null 2>&1; then
    local ramo; ramo="$(git branch --show-current)"
    info "$(t "Enviando para o GitHub (%s)..." "$ramo")"
    git push -u origin "$ramo" && ok "Enviado."
  else
    aviso "Sem GitHub ligado. Use: mpt conectar <url>"
  fi
}
