# Paperclip - Isoliertes Setup

Paperclip läuft vollständig in Docker, Agents werden in OpenSandbox-Sandboxes
ausgeführt. Alle ausgehenden Requests laufen durch mitmproxy zur Auditierung.

Agents können mit **OpenCode Zen** als LLM-Provider betrieben werden - dem
verwalteten Modell-Gateway des OpenCode-Teams.

## Architektur

```
Host (dein Rechner)
  └── Docker-Netzwerk: paperclip-internal
        ├── mitmproxy:8080     → Audit-Proxy, loggt allen Traffic nach ./logs/
        ├── opensandbox:8080   → Sandbox-Runtime für Agents
        └── paperclip:3100     → Control Plane (UI + API)
              └── Agents laufen in OpenSandbox-Sandboxes (nie auf dem Host)
                    └── OpenCode (mit Zen-Provider) → https://opencode.ai/zen/
```

**Was isoliert ist:**
- Paperclip sieht nur `./data/paperclip/` vom Host-Dateisystem
- Alle ausgehenden HTTP/HTTPS-Requests werden in `./logs/traffic.mitm` aufgezeichnet
- Agents laufen in wegwerfbaren OpenSandbox-Containern
- Paperclip läuft ohne Linux-Capabilities (`--cap-drop ALL`)

## Setup

### 1. Voraussetzungen

- Docker Desktop (oder Colima auf macOS)
- `cp .env.example .env` und API Keys eintragen
- OpenCode Zen API Key (optional, siehe unten)

### 2. mitmproxy CA-Zertifikat erzeugen

Einmalig, damit Paperclip HTTPS-Traffic über den Proxy leiten kann:

```bash
mkdir -p certs logs data/paperclip
docker run --rm -v "$(pwd)/certs:/home/mitmproxy/.mitmproxy" mitmproxy/mitmproxy mitmdump --quiet &
sleep 3 && kill %1
# Zertifikat liegt jetzt in ./certs/mitmproxy-ca-cert.pem
```

### 3. Starten

```bash
docker compose up -d
```

Paperclip UI: http://localhost:3100
mitmweb (Traffic-Audit): http://localhost:8081
OpenSandbox API: http://localhost:8090

### 4. Ersten Admin-Account anlegen (Bootstrap)

Beim ersten Start zeigt Paperclip "Instance setup required". Um den ersten
Admin-Account zu erstellen, muss eine Einladungs-URL generiert werden:

```bash
docker exec -w /app paperclip-paperclip-1 \
  node cli/node_modules/tsx/dist/cli.mjs cli/src/index.ts auth bootstrap-ceo
```

Der Befehl gibt eine URL aus, z.B.:
```
Invite URL: http://localhost:3100/invite/pcp_bootstrap_...
```

Diese URL im Browser öffnen und den Admin-Account registrieren. Die Einladung
ist 3 Tage gültig. Nach der Registrierung ist kein weiterer Bootstrap nötig.

**Hinweis:** `pnpm paperclipai auth bootstrap-ceo` (wie in der Paperclip-Doku
beschrieben) funktioniert im Docker-Container nicht direkt, da Corepack
versucht pnpm nachzuladen und dabei am mitmproxy-Zertifikat scheitert. Der
obige `node`-Befehl umgeht das.

### 6. OpenCode mit Zen-Provider konfigurieren

OpenCode Zen ist das verwaltete Modell-Gateway des OpenCode-Teams. Es wird wie
jeder andere Provider konfiguriert - der interne Provider-Name ist `opencode`.

**API Key holen:** https://opencode.ai/auth → Sign in → Create API Key

**API Key in Paperclip hinterlegen:**

Der Zen-Key kann nicht per Umgebungsvariable durchgereicht werden – er muss
manuell in der Paperclip-UI konfiguriert werden: Settings → Secrets → neues
Secret anlegen, dann im Agent unter "Environment Variables" als
`OPENCODE_ZEN_API_KEY` referenzieren.

**opencode.json für den Agent** (wird in die Sandbox injiziert):
```json
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "opencode": {
      "options": {
        "apiKey": "<OPENCODE_ZEN_API_KEY>"
      }
    }
  },
  "model": "opencode/claude-sonnet-4-6"
}
```

Verfügbare Modelle: `https://opencode.ai/zen/v1/models`

Alle Zen-Requests laufen über mitmproxy und sind damit vollständig auditierbar
(`https://opencode.ai/zen/` ist im Traffic-Log sichtbar).

**Zen deaktivieren** (falls nicht gewünscht):
```json
{
  "disabled_providers": ["opencode"]
}
```

### 7. Traffic auswerten

Live-Ansicht im Browser: http://localhost:8081

Oder auf der Kommandozeile:
```bash
docker exec paperclip-mitmproxy mitmproxy -r /logs/traffic.mitm
```

## OpenCode Zen - Hinweise

- Zen ist **optional** - ohne Zen-Key funktioniert Paperclip mit direkten
  Anthropic/OpenAI-Keys genauso
- Zen rechnet per Token ab (nicht per Subscription)
- Auto-Reload: ab < $5 Guthaben wird automatisch $20 nachgeladen (konfigurierbar)
- **Bring your own key:** Eigene Anthropic/OpenAI-Keys können parallel zu Zen
  genutzt werden - diese werden dann direkt beim Provider abgerechnet
- Der Provider-Name in `disabled_providers` ist `opencode` (nicht `zen`)

## Verzeichnisstruktur

```
paperclip/
├── docker-compose.yml
├── .env.example
├── .env                  # (nicht einchecken!)
├── certs/                # mitmproxy CA-Zertifikat
├── data/
│   └── paperclip/        # Paperclip-Daten (DB, Secrets, Storage)
└── logs/
    └── traffic.mitm      # Audit-Log aller HTTP/HTTPS-Requests
```

## Hinweise

- `./certs/` und `./.env` **nicht** in Git einchecken (secrets)
- Der OpenSandbox-Server benötigt Zugriff auf den Docker-Socket, um
  Sandbox-Container zu starten - das ist gewollt und auf `:ro` beschränkt
- mitmproxy läuft als transparenter Proxy; HTTPS wird entschlüsselt und
  neu verschlüsselt (Man-in-the-Middle durch eigenes CA-Zertifikat)
