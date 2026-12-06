# mpt atualizar  -> baixa a versão mais nova do GitHub, reinstala e mostra as novidades
source "$MPT_RAIZ/lib/tela.sh"

principal() {
  titulo "Atualizando o MollyPeka Terminal"
  precisa git || return 1
  local fonte="$MPT_HOME/fonte" antes="$MPT_VERSAO"

  if [[ -d "$fonte/.git" ]]; then
    info "Buscando novidades..."
    git -C "$fonte" pull -q --ff-only || { erro "Não consegui atualizar (sem internet?)."; return 1; }
  else
    info "Baixando do GitHub ($MPT_REPO)..."
    rm -rf "$fonte"
    if ! git clone -q --depth 20 "https://github.com/$MPT_REPO.git" "$fonte" 2>/dev/null; then
      erro "Não achei o repositório $MPT_REPO no GitHub."
      info "Quando ele for publicado, este comando passa a funcionar."
      return 1
    fi
  fi

  local depois; depois="$(head -1 "$fonte/VERSION" 2>/dev/null | tr -d '[:space:]')"
  bash "$fonte/instalar.sh" --silencioso || return 1
  rm -f "$MPT_HOME/versao-remota" "$MPT_HOME/.checado-hoje"

  if [[ "$depois" == "$antes" ]]; then
    ok "Você já está na versão mais nova ($antes)."
  else
    ok "Atualizado: $antes → $depois"
    mostrar_novidades "$fonte/CHANGELOG.md" "$antes"
    info "Digite ${ROSA}exec bash${R} para recarregar."
  fi

  if tem pkg && confirma "Atualizar também os pacotes do Termux?"; then
    pkg upgrade -y && ok "Pacotes atualizados."
  fi
}

# Mostra as entradas do CHANGELOG mais novas que a versão anterior
mostrar_novidades() {
  local arq="$1" ate="$2"
  [[ -f "$arq" ]] || return 0
  titulo "Novidades"
  awk -v ate="## $ate" 'index($0, ate)==1 {exit} /^## /{print "\n" $0; next} /^- /{print "  " $0}' "$arq" \
    | sed "s/^## /${ROSA}/; s/\$/${R}/"
  echo
}
