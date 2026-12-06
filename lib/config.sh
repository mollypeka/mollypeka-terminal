# Configuração simples chave=valor em ~/.mpt/config (só o dono lê)
MPT_CFG="$MPT_HOME/config"

cfg_get() {
  [[ -f "$MPT_CFG" ]] || return 1
  grep -m1 "^$1=" "$MPT_CFG" | cut -d= -f2-
}

cfg_set() {
  mkdir -p "$MPT_HOME"
  touch "$MPT_CFG" && chmod 600 "$MPT_CFG"
  grep -v "^$1=" "$MPT_CFG" > "$MPT_CFG.tmp" || true
  printf '%s=%s\n' "$1" "$2" >> "$MPT_CFG.tmp"
  mv "$MPT_CFG.tmp" "$MPT_CFG"
  chmod 600 "$MPT_CFG"
}
