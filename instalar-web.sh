#!/usr/bin/env bash
# Instala o MollyPeka Terminal direto do GitHub (Android/Termux, Linux, Mac, Windows Git Bash, WSL):
#   curl -fsSL https://raw.githubusercontent.com/mollypeka/mollypeka-terminal/main/instalar-web.sh | bash
set -e
REPO="https://github.com/mollypeka/mollypeka-terminal.git"
FONTE="$HOME/.mpt/fonte"

if ! command -v git >/dev/null 2>&1; then
  echo "Instalando o git..."
  if [[ -n "${PREFIX:-}" && "$PREFIX" == *com.termux* ]]; then pkg install -y git
  elif command -v brew >/dev/null; then brew install git
  elif command -v apt-get >/dev/null; then sudo apt-get update -qq && sudo apt-get install -y git
  elif command -v dnf >/dev/null; then sudo dnf install -y git
  elif command -v pacman >/dev/null; then sudo pacman -S --noconfirm git
  else echo "Instale o git e rode de novo."; exit 1; fi
fi

# O Mac vem com Bash 3.2; o MollyPeka precisa do 4+
BASH_BOM="bash"
if (( BASH_VERSINFO[0] < 4 )); then
  if command -v brew >/dev/null; then
    echo "Instalando um Bash mais novo (o do Mac é antigo)..."
    brew install bash
    BASH_BOM="$(brew --prefix)/bin/bash"
  else
    echo "O MollyPeka precisa do Bash 4+. Instale o Homebrew (https://brew.sh) e rode de novo."; exit 1
  fi
fi

mkdir -p "$HOME/.mpt"
if [[ -d "$FONTE/.git" ]]; then
  git -C "$FONTE" pull -q --ff-only
else
  rm -rf "$FONTE"; git clone -q --depth 20 "$REPO" "$FONTE"
fi
exec "$BASH_BOM" "$FONTE/instalar.sh"
