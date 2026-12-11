# MSI AI Robot Bridge — Operator Worker Spec (NRL-2026-0802-MSI-AIROBOT)

Ai Swami's server cannot dial your device. To let Ai Swami communicate with the
**MSI AI Robot** (MSI Center AI Engine) on this machine, run a small local HTTP
shim, expose it with a tunnel, and set the `MSI_AI_ROBOT_URL` secret.

Everything here is additive and read-only by default; the edge function refuses
any command that is not on the allow-list.

## 1. Endpoints the shim must expose

| Method | Path | Purpose |
| --- | --- | --- |
| GET | `/capabilities` | `{ "capabilities": ["ask", "thermal.read", ...] }` |
| GET | `/device/state` | Current scenario, fan/thermal/battery/performance readings |
| POST | `/ai-robot/ask` | `{ prompt, context?, source }` → `{ answer, ... }` |
| POST | `/ai-robot/command` | `{ command, args?, source }` → `{ result, ... }` |

Respond with `application/json` and HTTP 200 on success. If MSI AI Robot is not
running, return 503 with `{ "error": "ai_robot_unavailable" }`.

## 2. Allow-listed commands

`status`, `scenario.list`, `scenario.get`, `fan.read`, `thermal.read`,
`battery.read`, `performance.read`, `display.read`, `ai.profile.read`,
`ai.profile.suggest`

Anything else is rejected by `msi-ai-robot-bridge` with HTTP 403.

## 3. Minimal shim (Node, Windows)

```js
// msi-ai-robot-shim.mjs — run with: node msi-ai-robot-shim.mjs
import { createServer } from "node:http";
import { execFile } from "node:child_process";

const TOKEN = process.env.MSI_AI_ROBOT_TOKEN || ""; // must match the Ai Swami secret
const PORT = 8791;

const ps = (script) => new Promise((resolve) => {
  execFile("powershell.exe", ["-NoProfile", "-Command", script], { timeout: 20000 },
    (err, stdout, stderr) => resolve({ ok: !err, stdout: String(stdout).trim(), stderr: String(stderr).trim() }));
});

const json = (res, code, body) => {
  res.writeHead(code, { "Content-Type": "application/json" });
  res.end(JSON.stringify(body));
};

createServer(async (req, res) => {
  if (TOKEN && req.headers.authorization !== `Bearer ${TOKEN}`) return json(res, 401, { error: "unauthorized" });

  if (req.method === "GET" && req.url === "/capabilities") {
    return json(res, 200, { capabilities: ["ask", "status", "thermal.read", "battery.read", "performance.read"] });
  }

  if (req.method === "GET" && req.url === "/device/state") {
    const thermal = await ps("Get-CimInstance -Namespace root/wmi -ClassName MSAcpi_ThermalZoneTemperature | ConvertTo-Json -Compress");
    const battery = await ps("Get-CimInstance Win32_Battery | ConvertTo-Json -Compress");
    return json(res, 200, { thermal: thermal.stdout, battery: battery.stdout });
  }

  let body = {};
  try {
    body = JSON.parse(await new Promise((r) => { let d = ""; req.on("data", (c) => (d += c)); req.on("end", () => r(d || "{}")); }));
  } catch { return json(res, 400, { error: "bad_json" }); }

  if (req.method === "POST" && req.url === "/ai-robot/ask") {
    // Forward the prompt to MSI AI Robot. Replace this with your own automation
    // (MSI Center AI Engine CLI / UI automation / local model), then return text.
    return json(res, 200, { answer: `MSI AI Robot received: ${body.prompt}` });
  }

  if (req.method === "POST" && req.url === "/ai-robot/command") {
    return json(res, 200, { result: { command: body.command, note: "wire to MSI Center automation" } });
  }

  return json(res, 404, { error: "not_found" });
}).listen(PORT, "127.0.0.1", () => console.log(`MSI AI Robot shim on http://127.0.0.1:${PORT}`));
```

## 4. Expose and register

```bash
ngrok http 8791          # or: cloudflared tunnel --url http://127.0.0.1:8791
```

Then in Ai Swami (Master Admin), set:

- `MSI_AI_ROBOT_URL` = the public tunnel URL (e.g. `https://abc123.ngrok.app`)
- `MSI_AI_ROBOT_TOKEN` = the same bearer token the shim requires (optional but recommended)

## 5. Verify

Master Admin → **MSI AI Robot Bridge** → *Probe*. `state: ready` means Ai Swami
can talk to the robot. From code or the agent:

```js
await window.__msiAiRobotBridge.invoke({ mode: "ask", prompt: "current thermal state?" });
```

## Governance

Subordinate to Master Admin, Prime Directives, Protection Doctrine
(NRL-2026-0521-016), Anti-Corruption Guard, MCP Ethics Compliance
(NRL-2026-0526-003), and the Feature Preservation Mandate. Strictly additive;
no existing surface is modified or removed.
