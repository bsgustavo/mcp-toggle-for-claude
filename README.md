# MCP Toggle for Claude

Uma pequena interface gráfica para Windows que **ativa/desativa os servidores MCP do [Claude Desktop](https://claude.ai/download)** sem precisar excluí-los.

Dê dois cliques no atalho da Área de Trabalho, marque os servidores que quer ligados e clique em **OK**. Pronto. A janela fecha e **nada fica rodando em segundo plano**.

```
 ┌─ MCP Toggle - Claude Desktop ──────────────────┐
 │  Marcado = ATIVADO   /   Desmarcado = DESATIVADO  │
 │  ┌──────────────────────────────────────────────┐ │
 │  │ [x] filesystem                               │ │
 │  │ [x] github                                   │ │
 │  │ [x] memory                                   │ │
 │  │ [x] playwright                               │ │
 │  │ [ ] sqlite      ← desmarcado = desativado    │ │
 │  │ [x] brave-search                             │ │
 │  └──────────────────────────────────────────────┘ │
 │                       [   OK   ] [ Cancelar ]      │
 └────────────────────────────────────────────────────┘
```

---

## Por quê?

O Claude Desktop carrega **todos** os servidores listados em `mcpServers` no `claude_desktop_config.json`. Não existe um botão de liga/desliga, o JSON não permite comentários e adicionar `"disabled": true` a um servidor é **ignorado** pelo Claude Desktop (essa flag é coisa do Cursor/VS Code).

Então a única forma limpa de desligar um servidor é remover o bloco dele do arquivo — e lembrar como recolocá-lo depois. Esta ferramenta faz exatamente isso, com segurança:

- **Desativar** move o bloco de um servidor de `mcpServers` para uma chave irmã `mcpServersDisabled`, que o Claude Desktop ignora. Nada é perdido.
- **Ativar** move o bloco de volta.
- Um backup é gravado em `claude_desktop_config.json.bak` antes de cada alteração.

> ℹ️ O Claude Desktop só lê a configuração ao iniciar, então **reinicie o Claude Desktop** (saia pela bandeja do sistema e abra de novo) depois de alternar os servidores. Isso vale para qualquer método, inclusive editar o arquivo na mão.

---

## Requisitos

- **Windows** (usa WinForms nativo)
- **[PowerShell 7+](https://github.com/PowerShell/PowerShell)** (`pwsh`) — instale com `winget install --id Microsoft.PowerShell -e`
- **Claude Desktop** instalado (para que a configuração exista em `%APPDATA%\Claude\claude_desktop_config.json`)

---

## Instalação

### Opção 1 — Peça para o Claude instalar

Se você usa o **Claude Code** (ou o Claude Desktop com acesso a comandos), cole isto:

> Instale o **MCP Toggle for Claude** na minha máquina Windows. Rode isto no PowerShell:
> `irm https://raw.githubusercontent.com/bsgustavo/mcp-toggle-for-claude/main/install.ps1 | iex`
> Depois confirme que o atalho "MCP Toggle" está na minha Área de Trabalho.

### Opção 2 — Instalação em uma linha (PowerShell)

```powershell
irm https://raw.githubusercontent.com/bsgustavo/mcp-toggle-for-claude/main/install.ps1 | iex
```

### Opção 3 — Manual

```powershell
git clone https://github.com/bsgustavo/mcp-toggle-for-claude.git
cd mcp-toggle-for-claude
./install.ps1
```

O instalador copia os scripts para `%LOCALAPPDATA%\mcp-toggle-for-claude` e adiciona um atalho **MCP Toggle** na sua Área de Trabalho. Clique com o botão direito no atalho → *Fixar na barra de tarefas* / *Fixar no Iniciar* para deixá-lo à mão.

---

## Uso

**Interface gráfica** — dê dois cliques em **MCP Toggle** na Área de Trabalho. Marque/desmarque os servidores e clique em **OK**. Cancelar ou fechar (X) não altera nada.

**Linha de comando** (opcional):

```powershell
$tool = "$env:LOCALAPPDATA\mcp-toggle-for-claude\mcp-toggle.ps1"
pwsh $tool            # lista todos os MCPs com [ON]/[OFF]
pwsh $tool github     # alterna o MCP "github" entre ligado/desligado
```

Após qualquer alteração, **reinicie o Claude Desktop** para aplicar.

A lista é lida da sua configuração toda vez que a janela abre, então **qualquer MCP que você adicionar depois aparece automaticamente** — não há nada fixo no código.

---

## Trocando o ícone do atalho

O atalho vem com o ícone do PowerShell. Para trocar: clique com o botão direito em **MCP Toggle** → **Propriedades** → aba **Atalho** → **Alterar Ícone…** e escolha qualquer `.ico`, `.exe` ou `.dll` (por exemplo, `%SystemRoot%\System32\imageres.dll` tem um ícone de botão de energia). Mantenha arquivos `.ico` personalizados em um local permanente — o atalho guarda apenas o *caminho* do ícone.

---

## Desinstalação

```powershell
irm https://raw.githubusercontent.com/bsgustavo/mcp-toggle-for-claude/main/uninstall.ps1 | iex
```

Ou, a partir de um clone: `./uninstall.ps1`. Isso remove o atalho e a pasta de instalação. **A sua configuração do Claude permanece intacta** — reative antes os servidores que estiverem desativados, se quiser tê-los de volta.

---

## Segurança e o que a ferramenta altera

- Edita **somente** o `%APPDATA%\Claude\claude_desktop_config.json` e grava um backup `.bak` antes de cada alteração.
- **Nunca exclui** um servidor — desativar apenas o estaciona em `mcpServersDisabled`.
- A interface gráfica é uma janela modal: confirmar, cancelar ou fechá-la encerra o processo. Sem daemon, sem ícone na bandeja, sem processo em segundo plano.
- Código aberto, licença MIT — leia cada linha antes de executar.

---

## Como funciona (por baixo dos panos)

```jsonc
{
  "mcpServers": {
    "github": { "command": "npx", "args": ["-y", "@modelcontextprotocol/server-github"] }  // ativado
  },
  "mcpServersDisabled": {
    "sqlite": { "command": "uvx", "args": ["mcp-server-sqlite"] }                           // desativado (ignorado pelo Claude)
  }
}
```

Alternar um servidor move o bloco dele entre os dois objetos. É todo o truque.

---

## Licença

[MIT](LICENSE) © 2026 Gustavo ([bsgustavo](https://github.com/bsgustavo))
