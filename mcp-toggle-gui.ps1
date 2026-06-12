#requires -Version 7
<#
.SYNOPSIS
  Uma pequena interface gráfica para ativar/desativar servidores MCP do Claude
  Desktop sem excluí-los.
  Marcado = ativado (mcpServers) / Desmarcado = desativado (mcpServersDisabled).
  A lista é montada dinamicamente a partir da configuração, então MCPs recém-adicionados aparecem automaticamente.
  Janela modal: confirmar, cancelar ou fechar encerra o processo. Nada continua rodando.

.PARAMETER Probe
  Modo de teste: lê a configuração e lista os MCPs SEM mostrar a janela e
  SEM alterar nada. Útil para verificar a sua instalação.

.EXAMPLE
  pwsh ./mcp-toggle-gui.ps1
  pwsh ./mcp-toggle-gui.ps1 -Probe
#>
param([switch]$Probe)

# --- Oculta a janela do console (apenas no modo normal) ---
if (-not $Probe) {
    $win32 = @'
using System;
using System.Runtime.InteropServices;
public static class ConsoleWin {
    [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
    [DllImport("user32.dll")]   public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
}
'@
    try { Add-Type -TypeDefinition $win32 -ErrorAction Stop; [ConsoleWin]::ShowWindow([ConsoleWin]::GetConsoleWindow(), 0) | Out-Null } catch {}
}

$cfg = "$env:APPDATA\Claude\claude_desktop_config.json"

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

function Show-Box($msg, $icon) {
    [System.Windows.Forms.MessageBox]::Show($msg, 'MCP Toggle', 'OK', $icon) | Out-Null
}

# --- Lê a configuração ---
if (-not (Test-Path $cfg)) {
    if ($Probe) { "ERRO: configuração não encontrada: $cfg"; return }
    Show-Box "Configuração do Claude Desktop não encontrada:`n$cfg" 'Error'; return
}
try {
    $json = Get-Content -Raw $cfg | ConvertFrom-Json -AsHashtable
} catch {
    if ($Probe) { "ERRO ao ler o JSON: $($_.Exception.Message)"; return }
    Show-Box "Falha ao ler o JSON da configuração:`n$($_.Exception.Message)" 'Error'; return
}

if (-not $json.ContainsKey('mcpServers')         -or $null -eq $json.mcpServers)         { $json.mcpServers = @{} }
if (-not $json.ContainsKey('mcpServersDisabled') -or $null -eq $json.mcpServersDisabled) { $json.mcpServersDisabled = @{} }

# Mapeia nome -> definição (dos dois grupos) + estado inicial (ativado?)
$defs = @{}
foreach ($k in $json.mcpServers.Keys)         { $defs[$k] = $json.mcpServers[$k] }
foreach ($k in $json.mcpServersDisabled.Keys) { $defs[$k] = $json.mcpServersDisabled[$k] }

$names = @($defs.Keys | Sort-Object)
$onSet = [System.Collections.Generic.HashSet[string]]::new([string[]]@($json.mcpServers.Keys))

# --- Modo de teste: lista e sai, sem janela ---
if ($Probe) {
    "Configuração: $cfg"
    "Total de MCPs: $($names.Count)"
    foreach ($n in $names) { "  [{0}] {1}" -f $(if ($onSet.Contains($n)) { 'ON ' } else { 'OFF' }), $n }
    "PROBE OK (janela NÃO exibida, nada alterado)"
    return
}

# --- Monta a janela ---
$form = New-Object System.Windows.Forms.Form
$form.Text            = 'MCP Toggle - Claude Desktop'
$form.StartPosition   = 'CenterScreen'
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox     = $false
$form.MinimizeBox     = $false
$form.ClientSize      = New-Object System.Drawing.Size(380, 400)
$form.Topmost         = $true

$lbl = New-Object System.Windows.Forms.Label
$lbl.Text     = 'Marcado = ATIVADO     /     Desmarcado = DESATIVADO'
$lbl.AutoSize = $true
$lbl.Location = New-Object System.Drawing.Point(14, 14)
$form.Controls.Add($lbl)

$clb = New-Object System.Windows.Forms.CheckedListBox
$clb.Location       = New-Object System.Drawing.Point(14, 40)
$clb.Size           = New-Object System.Drawing.Size(352, 300)
$clb.CheckOnClick   = $true
$clb.IntegralHeight = $false
foreach ($n in $names) { [void]$clb.Items.Add($n, $onSet.Contains($n)) }
$form.Controls.Add($clb)

$ok = New-Object System.Windows.Forms.Button
$ok.Text         = 'OK'
$ok.Size         = New-Object System.Drawing.Size(100, 32)
$ok.Location     = New-Object System.Drawing.Point(160, 352)
$ok.DialogResult = [System.Windows.Forms.DialogResult]::OK
$form.Controls.Add($ok)
$form.AcceptButton = $ok

$cancel = New-Object System.Windows.Forms.Button
$cancel.Text         = 'Cancelar'
$cancel.Size         = New-Object System.Drawing.Size(100, 32)
$cancel.Location     = New-Object System.Drawing.Point(266, 352)
$cancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
$form.Controls.Add($cancel)
$form.CancelButton = $cancel

$result = $form.ShowDialog()

# Cancelado ou fechado no X: não altera nada
if ($result -ne [System.Windows.Forms.DialogResult]::OK) { $form.Dispose(); return }

# Reconstrói os grupos a partir do estado das caixas de seleção
$on  = [ordered]@{}
$off = [ordered]@{}
for ($i = 0; $i -lt $clb.Items.Count; $i++) {
    $name = [string]$clb.Items[$i]
    if ($clb.GetItemChecked($i)) { $on[$name] = $defs[$name] } else { $off[$name] = $defs[$name] }
}
$form.Dispose()

$json.mcpServers = $on
if ($off.Count -gt 0) { $json.mcpServersDisabled = $off }
elseif ($json.ContainsKey('mcpServersDisabled')) { $json.Remove('mcpServersDisabled') }

# Backup + gravação
try {
    Copy-Item $cfg "$cfg.bak" -Force
    $json | ConvertTo-Json -Depth 100 | Set-Content -Encoding UTF8 $cfg
} catch {
    Show-Box "Falha ao salvar:`n$($_.Exception.Message)" 'Error'; return
}

$onNames  = if ($on.Count)  { $on.Keys  -join ', ' } else { '(nenhum)' }
$offNames = if ($off.Count) { $off.Keys -join ', ' } else { '(nenhum)' }
Show-Box "Configuração salva (backup em .bak).`n`nATIVADOS: $onNames`nDESATIVADOS: $offNames`n`nReinicie o Claude Desktop (saia pela bandeja do sistema e abra de novo) para aplicar." 'Information'
