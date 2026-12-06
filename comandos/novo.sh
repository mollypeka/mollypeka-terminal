# mpt novo <tipo> <nome>
garante_git_usuario() {
  precisa git || return 1
  if [[ -z "$(git config --global user.name)" ]]; then
    local nome email
    read -rp "${ROSA}?${R} Seu nome para o Git: " nome
    read -rp "${ROSA}?${R} Seu e-mail do GitHub: " email
    git config --global user.name "$nome"
    git config --global user.email "$email"
    git config --global init.defaultBranch main
  fi
}

principal() {
  local tipo="${1:-}" nome="${2:-}"
  if [[ -z "$tipo" || -z "$nome" ]]; then
    echo "$(_tr "Uso: mpt novo <site|node|python|vazio> <nome>")"
    return 1
  fi
  if [[ ! "$nome" =~ ^[A-Za-z0-9._-]+$ ]]; then
    erro "Use só letras, números, ponto, - ou _ no nome."; return 1
  fi
  if [[ -e "$nome" ]]; then erro "$(t "Já existe uma pasta '%s' aqui." "$nome")"; return 1; fi
  garante_git_usuario || return 1

  mkdir -p "$nome" && cd "$nome" || return 1
  printf "# %s\n\nCriado com o MollyPeka Terminal.\n" "$nome" > README.md

  case "$tipo" in empty|vacio) tipo=vazio ;; esac
  case "$tipo" in
    site)
      cat > index.html <<EOF
<!DOCTYPE html>
<html lang="pt-BR">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>$nome</title>
  <link rel="stylesheet" href="style.css">
</head>
<body>
  <h1>$nome</h1>
  <script src="script.js"></script>
</body>
</html>
EOF
      printf "body { font-family: sans-serif; background: #0d0d0d; color: #f5f5f5; }\nh1 { color: #ff5fae; }\n" > style.css
      printf "console.log('%s funcionando');\n" "$nome" > script.js
      printf ".DS_Store\n" > .gitignore
      ;;
    node)
      precisa node nodejs || return 1
      printf '{\n  "name": "%s",\n  "version": "1.0.0",\n  "main": "index.js",\n  "scripts": { "start": "node index.js" }\n}\n' "$nome" > package.json
      printf "console.log('Olá do %s!');\n" "$nome" > index.js
      printf "node_modules/\n.env\n" > .gitignore
      ;;
    python)
      printf "def main():\n    print('Olá do %s!')\n\n\nif __name__ == '__main__':\n    main()\n" "$nome" > main.py
      : > requirements.txt
      printf "__pycache__/\n.venv/\n.env\n" > .gitignore
      ;;
    vazio) : ;;
    *) erro "$(t "Tipo desconhecido: %s (use site, node, python ou vazio)" "$tipo")"; cd ..; rm -rf "$nome"; return 1 ;;
  esac

  git init -q && git add -A && git commit -qm "Projeto criado com MollyPeka Terminal"
  ok "$(t "Projeto '%s' (%s) criado em %s" "$nome" "$tipo" "$(pwd)")"
  info "$(t "Entre na pasta: %scd %s%s" "${ROSA}" "$nome" "${R}")"
  info "$(t "Ligar ao GitHub: %smpt conectar <url-do-repositorio>%s" "${ROSA}" "${R}")"
}
