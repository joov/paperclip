# MCP-Server und Paperclip

Es gibt zwei verschiedene MCP-Ebenen in diesem Setup:

## 1. paperclip-mcp: Paperclip von außen steuern

`paperclip-mcp` ist ein MCP-Server, der Paperclips REST-API als MCP-Tools
exponiert. Damit kann ein Mensch (nicht ein Agent) Paperclip über Claude
Desktop, OpenCode oder Cursor steuern.

**Für wen:** Human Operator, der Paperclip über seinen eigenen AI-Client
verwalten möchte.

```bash
# In OpenCode (dieser Session hier):
PAPERCLIP_BASE_URL=http://localhost:3100 \
PAPERCLIP_API_KEY=pcp_board_... \
uvx paperclip-mcp
```

Oder in `~/.config/opencode/opencode.json`:
```json
{
  "mcpServers": {
    "paperclip": {
      "command": "uvx",
      "args": ["paperclip-mcp", "--transport", "stdio"],
      "env": {
        "PAPERCLIP_BASE_URL": "http://localhost:3100",
        "PAPERCLIP_API_KEY": "pcp_board_..."
      }
    }
  }
}
```

API Key holen: Paperclip UI → Settings → API Keys

## 2. MCP-Server für Agents konfigurieren (in Paperclip)

Agents, die als `claude_local` laufen, können eigene MCP-Server nutzen.
Diese werden direkt in der Paperclip-UI konfiguriert:

Paperclip UI → Agent → Tab "MCP Servers" → stdio / SSE / HTTP

Aktuell nur für `claude_local`-Agents unterstützt (Stand: Mai 2026).

## 3. OpenSandbox MCP: Sandboxes als MCP-Tool

OpenSandbox bringt einen eigenen MCP-Server mit, der Sandbox-Lifecycle,
Command-Execution und Dateioperationen als MCP-Tools exponiert.

```bash
pip install opensandbox-mcp
opensandbox-mcp --domain localhost:8090 --protocol http
```

**Geplant für Paperclip:** Die OpenSandbox-Integration in Paperclip
(PR #621 / #4415) ist noch experimentell. Eine native MCP-basierte
Sandbox-Verwaltung direkt aus Paperclip heraus ist bisher nicht geplant -
OpenSandbox wird als HTTP-Provider angebunden, nicht über MCP.

## Übersicht

| MCP-Server | Zweck | Nutzer |
|---|---|---|
| `paperclip-mcp` | Paperclip über AI-Client steuern | Human Operator |
| Agent MCP Servers | Tools für Agents bereitstellen | Agents (claude_local) |
| `opensandbox-mcp` | Sandboxes als MCP-Tool | Human / externe Agents |

