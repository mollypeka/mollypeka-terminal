#!/usr/bin/env bash
# Remove o MollyPeka Terminal e devolve o visual antigo
BASE="${PREFIX:-$HOME/.local}"
rm -f "$BASE/bin/mpt"
rm -rf "$BASE/share/mollypeka-terminal"
sed -i '/>>> mollypeka-terminal >>>/,/<<< mollypeka-terminal <<</d' "$HOME/.bashrc" 2>/dev/null
for f in colors.properties termux.properties; do
  if [[ -f "$HOME/.termux/$f.antes-mpt" ]]; then
    mv "$HOME/.termux/$f.antes-mpt" "$HOME/.termux/$f"
  else
    rm -f "$HOME/.termux/$f"
  fi
done
rm -f "$HOME/.hushlogin"
command -v termux-reload-settings >/dev/null 2>&1 && termux-reload-settings
echo "MollyPeka Terminal removido. Suas extensões e configuração continuam em ~/.mpt (apague se quiser)."
