# Instala o MollyPeka Terminal no Windows (PowerShell):
#   irm https://raw.githubusercontent.com/mollypeka/mollypeka-terminal/main/instalar.ps1 | iex
# O MollyPeka roda no Git Bash (vem com o Git para Windows). Se preferir, use o WSL e o instalar-web.sh.

$ErrorActionPreference = "Stop"
Write-Host "MollyPeka Terminal - instalador para Windows" -ForegroundColor Magenta

$bash = @("$env:ProgramFiles\Git\bin\bash.exe", "${env:ProgramFiles(x86)}\Git\bin\bash.exe", "$env:LOCALAPPDATA\Programs\Git\bin\bash.exe") |
        Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1

if (-not $bash) {
    Write-Host "Instalando o Git para Windows (traz o Git Bash)..." -ForegroundColor Yellow
    winget install -e --id Git.Git --accept-source-agreements --accept-package-agreements
    $bash = "$env:ProgramFiles\Git\bin\bash.exe"
    if (-not (Test-Path $bash)) { Write-Host "Feche e abra o PowerShell e rode o comando de novo." -ForegroundColor Yellow; return }
}

if (-not (Get-Command jq -ErrorAction SilentlyContinue)) {
    Write-Host "Instalando o jq..." -ForegroundColor Yellow
    winget install -e --id jqlang.jq --accept-source-agreements --accept-package-agreements
}

& $bash -lc "curl -fsSL https://raw.githubusercontent.com/mollypeka/mollypeka-terminal/main/instalar-web.sh | bash"
Write-Host ""
Write-Host "Pronto! Abra o 'Git Bash' pelo menu Iniciar e digite: mpt ajuda" -ForegroundColor Green
