# mpt tema [nome]  -> troca as cores do Termux
principal() {
  local nome="${1:-}" arq
  if [[ -z "$nome" ]]; then
    titulo "Temas"
    for arq in "$MPT_RAIZ"/tema/*.cores; do
      printf "  %s%s%s\n" "$ROSA" "$(basename "$arq" .cores)" "$R"
    done
    echo "$(_tr "  Uso: mpt tema <nome>")"
    return 0
  fi
  arq="$MPT_RAIZ/tema/$nome.cores"
  [[ "$nome" =~ ^[a-z0-9-]+$ && -f "$arq" ]] || { erro "$(t "Tema '%s' não existe." "$nome")"; return 1; }
  if [[ "$MPT_SO" != android ]]; then
    cfg_set tema "$nome"
    aviso "As cores do terminal só mudam sozinhas no Termux. No seu sistema, escolha um tema escuro nas configurações do app de terminal."
    return 0
  fi
  mkdir -p "$HOME/.termux"
  cp "$arq" "$HOME/.termux/colors.properties"
  tem termux-reload-settings && termux-reload-settings
  cfg_set tema "$nome"
  ok "$(t "Tema '%s' aplicado." "$nome")"
}
