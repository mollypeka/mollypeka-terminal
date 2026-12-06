# Instalar pacotes em qualquer sistema: pkg (Termux), apt, dnf, pacman, zypper, apk, brew (Mac) e winget (Windows)
tem() { command -v "$1" >/dev/null 2>&1; }

mpt_gerenciador() {
  if [[ "${MPT_SO:-}" == android ]] && tem pkg; then echo pkg; return; fi
  local g
  for g in brew apt-get dnf pacman zypper apk winget; do
    tem "$g" && { echo "$g"; return; }
  done
  tem winget.exe && { echo winget; return; }
  echo nenhum
}

_sudo() {  # usa sudo só quando precisa (Linux sem ser root)
  if [[ "$(id -u 2>/dev/null)" == 0 ]] || ! tem sudo; then "$@"; else sudo "$@"; fi
}

# nome do pacote em cada gerenciador
mpt_nome_pacote() {  # mpt_nome_pacote <gerenciador> <pacote>
  local g="$1" p="$2"
  case "$g:$p" in
    winget:git) echo Git.Git ;;            winget:nodejs|winget:node|winget:nodejs-lts) echo OpenJS.NodeJS.LTS ;;
    winget:python) echo Python.Python.3.12 ;; winget:jq) echo jqlang.jq ;;
    winget:curl) echo cURL.cURL ;;          winget:mpv) echo mpv.net ;;
    winget:golang) echo GoLang.Go ;;        winget:rust) echo Rustlang.Rustup ;;
    winget:openjdk-*) echo "EclipseAdoptium.Temurin.${p#openjdk-}.JDK" ;;
    brew:nodejs|brew:nodejs-lts) echo node ;; brew:golang) echo go ;;
    brew:openjdk-*) echo "openjdk@${p#openjdk-}" ;;
    apt-get:nodejs-lts|dnf:nodejs-lts) echo nodejs ;;
    apt-get:python|dnf:python|zypper:python) echo python3 ;;
    apt-get:openjdk-*) echo "openjdk-${p#openjdk-}-jdk" ;;
    dnf:openjdk-*) echo "java-${p#openjdk-}-openjdk-devel" ;;
    pacman:nodejs-lts) echo nodejs-lts-iron ;; pacman:golang) echo go ;;
    pacman:openjdk-*) echo "jdk${p#openjdk-}-openjdk" ;;
    apk:python) echo python3 ;;             apk:golang) echo go ;;
    pkg:lua54) echo lua54 ;;                *:lua54) echo lua ;;
    *) echo "$p" ;;
  esac
}

pkg_instalar() {
  local g; g="$(mpt_gerenciador)"
  local nomes=() p
  for p in "$@"; do nomes+=("$(mpt_nome_pacote "$g" "$p")"); done
  case "$g" in
    pkg)     pkg install -y "${nomes[@]}" ;;
    apt-get) _sudo apt-get install -y "${nomes[@]}" ;;
    dnf)     _sudo dnf install -y "${nomes[@]}" ;;
    pacman)  _sudo pacman -S --noconfirm --needed "${nomes[@]}" ;;
    zypper)  _sudo zypper --non-interactive install "${nomes[@]}" ;;
    apk)     _sudo apk add "${nomes[@]}" ;;
    brew)    brew install "${nomes[@]}" ;;
    winget)  local w; w="$(tem winget && echo winget || echo winget.exe)"
             for p in "${nomes[@]}"; do "$w" install -e --id "$p" --accept-source-agreements --accept-package-agreements || return 1; done ;;
    *)       erro "$(t "Não achei um gerenciador de pacotes. Instale manualmente: %s" "$*")"; return 1 ;;
  esac
}

pkg_remover() {
  local g; g="$(mpt_gerenciador)"
  local p; p="$(mpt_nome_pacote "$g" "$1")"
  case "$g" in
    pkg)     pkg uninstall -y "$p" ;;
    apt-get) _sudo apt-get remove -y "$p" ;;
    dnf)     _sudo dnf remove -y "$p" ;;
    pacman)  _sudo pacman -R --noconfirm "$p" ;;
    zypper)  _sudo zypper --non-interactive remove "$p" ;;
    apk)     _sudo apk del "$p" ;;
    brew)    brew uninstall "$p" ;;
    winget)  "$(tem winget && echo winget || echo winget.exe)" uninstall -e --id "$p" ;;
    *)       return 1 ;;
  esac
}

pkg_atualizar_tudo() {
  case "$(mpt_gerenciador)" in
    pkg)     pkg upgrade -y ;;
    apt-get) _sudo apt-get update && _sudo apt-get upgrade -y ;;
    dnf)     _sudo dnf upgrade -y ;;
    pacman)  _sudo pacman -Syu --noconfirm ;;
    zypper)  _sudo zypper --non-interactive update ;;
    apk)     _sudo apk upgrade ;;
    brew)    brew upgrade ;;
    winget)  "$(tem winget && echo winget || echo winget.exe)" upgrade --all ;;
    *)       return 1 ;;
  esac
}

# Garante que um programa existe, instalando o pacote se faltar
precisa() {  # precisa <programa> [pacote]
  tem "$1" && return 0
  info "$(t "Instalando %s..." "${2:-$1}")"
  pkg_instalar "${2:-$1}"
}
