#!/usr/bin/env bash
# Remove o MollyPeka Terminal (qualquer sistema) e devolve o visual antigo do Termux
if [[ -n "${PREFIX:-}" && "$PREFIX" == *com.termux* ]]; then BASE="$PREFIX"; else BASE="$HOME/.local"; fi
rm -f "$BASE/bin/mpt"
rm -rf "$BASE/share/mollypeka-terminal"
for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
  [[ -f "$rc" ]] || continue
  if sed --version >/dev/null 2>&1; then sed -i '/>>> mollypeka-terminal >>>/,/<<< mollypeka-terminal <<</d' "$rc"
  else sed -i '' '/>>> mollypeka-terminal >>>/,/<<< mollypeka-terminal <<</d' "$rc"; fi
done
if [[ -d "$HOME/.termux" ]]; then
  for f in colors.properties termux.properties; do
    if [[ -f "$HOME/.termux/$f.antes-mpt" ]]; then mv "$HOME/.termux/$f.antes-mpt" "$HOME/.termux/$f"
    elif [[ "$f" == colors.properties ]]; then rm -f "$HOME/.termux/$f"; fi
  done
  rm -f "$HOME/.hushlogin"
  command -v termux-reload-settings >/dev/null 2>&1 && termux-reload-settings
fi
command -v crontab >/dev/null 2>&1 && { crontab -l 2>/dev/null | grep -v '# mpt-cuidar' | crontab - 2>/dev/null; }
echo "MollyPeka Terminal removido. Sua configuração continua em ~/.mpt (apague se quiser)."
