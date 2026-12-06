# mpt app  -> prepara o Termux para o app da Molly conversar com ele
principal() {
  titulo "App da Molly"
  local prop="$HOME/.termux/termux.properties"
  mkdir -p "$HOME/.termux"; touch "$prop"
  if grep -q '^[[:space:]]*allow-external-apps' "$prop"; then
    sed -i 's/^[[:space:]]*allow-external-apps.*/allow-external-apps = true/' "$prop"
  else
    printf '\nallow-external-apps = true\n' >> "$prop"
  fi
  tem termux-reload-settings && termux-reload-settings
  ok "Termux liberado para o app da Molly."
  precisa jq >/dev/null
  echo
  echo "  $(_tr "No app da Molly, toque em Permitir quando ele pedir para controlar o Termux.")"
  echo "  $(_tr "Se não pedir: Configurações > Apps > Molly > Permissões > Termux > Permitir.")"
}
