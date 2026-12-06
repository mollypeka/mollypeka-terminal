# Cores e mensagens do MollyPeka Terminal
ROSA=$'\033[38;5;205m'
ROSA2=$'\033[38;5;218m'
BRANCO=$'\033[97m'
CINZA=$'\033[90m'
VERDE=$'\033[92m'
VERMELHO=$'\033[91m'
AMARELO=$'\033[93m'
N=$'\033[1m'
R=$'\033[0m'

ok()     { printf "%s✔%s %s\n" "$VERDE" "$R" "$*"; }
erro()   { printf "%s✘%s %s\n" "$VERMELHO" "$R" "$*" >&2; }
info()   { printf "%s➜%s %s\n" "$ROSA" "$R" "$*"; }
aviso()  { printf "%s!%s %s\n" "$AMARELO" "$R" "$*"; }
titulo() { printf "\n%s%s━━ %s ━━%s\n" "$ROSA" "$N" "$*" "$R"; }

# confirma "pergunta"  -> retorna 0 se o usuário digitar s
confirma() {
  local r
  read -rp "${ROSA}?${R} $* [s/N] " r
  [[ $r =~ ^[sS] ]]
}

gato() {
  printf "%s   /\\_/\\  %s\n" "$ROSA" "$R"
  printf "%s  ( %s•.•%s )  %s%sMollyPeka Terminal%s %s%s%s\n" "$ROSA" "$BRANCO" "$ROSA" "$R" "$N" "$R" "$CINZA" "${MPT_VERSAO:-}" "$R"
  printf "%s   > %s♥%s <   %sdigite %smpt ajuda%s\n\n" "$ROSA" "$ROSA2" "$ROSA" "$CINZA" "$ROSA" "$R"
}
