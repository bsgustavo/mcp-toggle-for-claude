<#
.SYNOPSIS
  Remove o "MCP Toggle for Claude": exclui o atalho da Área de Trabalho e a pasta de instalação.
  A sua configuração do Claude Desktop permanece intacta. Se você tinha servidores desativados,
  reative-os primeiro (abra a interface gráfica e marque-os) se quiser tê-los de volta.

.PARAMETER InstallDir
  A pasta a ser removida. Padrão: %LOCALAPPDATA%\mcp-toggle-for-claude
#>
param([string]$InstallDir = "$env:LOCALAPPDATA\mcp-toggle-for-claude")

$lnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'MCP Toggle.lnk'
if (Test-Path $lnk)        { Remove-Item $lnk -Force;             Write-Host "Atalho removido: $lnk" }
if (Test-Path $InstallDir) { Remove-Item $InstallDir -Recurse -Force; Write-Host "Pasta removida:  $InstallDir" }

Write-Host "A sua configuração do Claude permaneceu intacta. Qualquer MCP em 'mcpServersDisabled' continua desativado até ser reativado." -ForegroundColor Yellow
