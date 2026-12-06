principal() {
  titulo "Linguagens instaladas"
  local -a itens=(
    "git|git --version"
    "node|node --version"
    "python|python --version"
    "java|java -version"
    "go|go version"
    "rust|rustc --version"
    "c/c++|clang --version"
    "php|php --version"
    "ruby|ruby --version"
    "kotlin|kotlin -version"
    "lua|lua -v"
  )
  local item nome cmd v
  for item in "${itens[@]}"; do
    nome="${item%%|*}"; cmd="${item#*|}"
    if tem "${cmd%% *}"; then
      v="$($cmd 2>&1 | head -1)"
      printf "  %s✔%s %-8s %s%s%s\n" "$VERDE" "$R" "$nome" "$CINZA" "$v" "$R"
    else
      printf "  %s·%s %-8s %snão instalado%s\n" "$CINZA" "$R" "$nome" "$CINZA" "$R"
    fi
  done
  if tem mise; then
    titulo "Versões do mise"
    mise ls 2>/dev/null || true
  fi
}
