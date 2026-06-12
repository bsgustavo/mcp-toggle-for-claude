#requires -Version 7
<#
.SYNOPSIS
  Versão em linha de comando da interface gráfica: ativa/desativa um servidor MCP
  do Claude Desktop sem excluí-lo. Servidores desativados ficam estacionados em
  "mcpServersDisabled" (uma chave que o Claude Desktop ignora) e podem ser
  reativados a qualquer momento.

.EXAMPLE
  pwsh ./mcp-toggle.ps1            # lista todos os MCPs com [ON]/[OFF]
  pwsh ./mcp-toggle.ps1 sqlcl     # alterna o MCP "sqlcl" entre ligado/desligado
#>
param([string]$Name)

$cfg = "$env:APPDATA\Claude\claude_desktop_config.json"
if (-not (Test-Path $cfg)) { Write-Host "Configuração não encontrada: $cfg" -ForegroundColor Red; return }

$json = Get-Content -Raw $cfg | ConvertFrom-Json -AsHashtable
if (-not $json.mcpServers)         { $json.mcpServers = [ordered]@{} }
if (-not $json.mcpServersDisabled) { $json.mcpServersDisabled = [ordered]@{} }

# Sem argumento: apenas lista o estado atual
if (-not $Name) {
    Write-Host ""
    foreach ($k in ($json.mcpServers.Keys | Sort-Object))         { Write-Host "  [ON ] $k" -ForegroundColor Green }
    foreach ($k in ($json.mcpServersDisabled.Keys | Sort-Object)) { Write-Host "  [OFF] $k" -ForegroundColor DarkGray }
    Write-Host ""
    return
}

if ($json.mcpServers.ContainsKey($Name)) {
    $json.mcpServersDisabled[$Name] = $json.mcpServers[$Name]
    $json.mcpServers.Remove($Name)
    $state = "DESATIVADO"; $color = "DarkYellow"
}
elseif ($json.mcpServersDisabled.ContainsKey($Name)) {
    $json.mcpServers[$Name] = $json.mcpServersDisabled[$Name]
    $json.mcpServersDisabled.Remove($Name)
    $state = "ATIVADO"; $color = "Green"
}
else {
    Write-Host "MCP '$Name' não encontrado. Disponíveis:" -ForegroundColor Red
    foreach ($k in ($json.mcpServers.Keys + $json.mcpServersDisabled.Keys | Sort-Object)) { Write-Host "  - $k" }
    return
}

# Backup antes de gravar
Copy-Item $cfg "$cfg.bak" -Force
$json | ConvertTo-Json -Depth 100 | Set-Content -Encoding UTF8 $cfg

Write-Host "MCP '$Name' => $state." -ForegroundColor $color
Write-Host "Reinicie o Claude Desktop (saia pela bandeja do sistema e abra de novo) para aplicar." -ForegroundColor Cyan
