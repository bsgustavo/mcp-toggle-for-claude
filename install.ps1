<#
.SYNOPSIS
  Instala o "MCP Toggle for Claude": copia os scripts para um local estável e
  cria um atalho "MCP Toggle" na sua Área de Trabalho.

  Funciona de duas formas automaticamente:
    - Rodado a partir de um repositório clonado -> copia os arquivos de script locais.
    - Rodado remotamente (irm | iex)            -> baixa os arquivos de script do GitHub.

.PARAMETER InstallDir
  Onde instalar os scripts. Padrão: %LOCALAPPDATA%\mcp-toggle-for-claude

.PARAMETER NoShortcut
  Pula a criação do atalho na Área de Trabalho.

.EXAMPLE
  irm https://raw.githubusercontent.com/bsgustavo/mcp-toggle-for-claude/main/install.ps1 | iex

.EXAMPLE
  ./install.ps1            # a partir de um repositório clonado
#>
param(
    [string]$InstallDir = "$env:LOCALAPPDATA\mcp-toggle-for-claude",
    [switch]$NoShortcut
)

$ErrorActionPreference = 'Stop'
$repoRaw = 'https://raw.githubusercontent.com/bsgustavo/mcp-toggle-for-claude/main'
$files   = @('mcp-toggle-gui.ps1', 'mcp-toggle.ps1')

Write-Host "Instalando o MCP Toggle for Claude..." -ForegroundColor Cyan

# 1) A interface gráfica precisa do PowerShell 7 (pwsh). Avisa se estiver ausente.
$pwsh = Get-Command pwsh -ErrorAction SilentlyContinue
if (-not $pwsh) {
    Write-Warning "PowerShell 7 (pwsh) não foi encontrado - a interface gráfica precisa dele."
    Write-Host "  Instale com:  winget install --id Microsoft.PowerShell -e" -ForegroundColor Yellow
}

# 2) Cria a pasta de instalação
New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null

# 3) Coloca os arquivos de script (copia localmente se existirem, senão baixa)
$localRoot = $PSScriptRoot
foreach ($f in $files) {
    $dest     = Join-Path $InstallDir $f
    $localSrc = if ($localRoot) { Join-Path $localRoot $f } else { $null }
    if ($localSrc -and (Test-Path $localSrc)) {
        Copy-Item $localSrc $dest -Force
        Write-Host "  copiado     $f" -ForegroundColor DarkGray
    } else {
        Invoke-RestMethod "$repoRaw/$f" -OutFile $dest
        Write-Host "  baixado     $f" -ForegroundColor DarkGray
    }
}

# 4) Atalho na Área de Trabalho (aponta para o alias de execução estável do pwsh)
if (-not $NoShortcut) {
    $target = "$env:LOCALAPPDATA\Microsoft\WindowsApps\pwsh.exe"
    if (-not (Test-Path $target)) { $target = if ($pwsh) { $pwsh.Source } else { 'pwsh.exe' } }
    $gui = Join-Path $InstallDir 'mcp-toggle-gui.ps1'
    $lnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'MCP Toggle.lnk'

    $ws = New-Object -ComObject WScript.Shell
    $sc = $ws.CreateShortcut($lnk)
    $sc.TargetPath       = $target
    $sc.Arguments        = "-NoProfile -WindowStyle Hidden -File `"$gui`""
    $sc.WorkingDirectory = $InstallDir
    $sc.WindowStyle      = 7   # minimizado -> evita o flash do console
    $sc.IconLocation     = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe,0"
    $sc.Description       = "Ativar/desativar servidores MCP do Claude Desktop"
    $sc.Save()
    Write-Host "  atalho      $lnk" -ForegroundColor DarkGray
}

Write-Host ""
Write-Host "Concluído. Dê dois cliques em 'MCP Toggle' na Área de Trabalho para abrir a janela de alternância." -ForegroundColor Green
Write-Host "Instalado em: $InstallDir"
