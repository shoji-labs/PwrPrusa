---
name: prusa-printer-api
description: "Read before querying or controlling a Prusa printer through PrusaLink, checking print status or progress, or uploading and starting G-code. Covers reading a printer on an isolated network through Home Assistant's PrusaLink integration, that Prusa Connect has no public API, PwrPrusa's cmdlets and probe-based authentication, which endpoints are verified versus guessed, the status-versus-job disagreement, and the rule that nothing may start, pause or cancel a print without an explicit request."
---

# PwrPrusa - the printer's API

REST client for **PrusaLink**, the HTTP API the printer serves itself on the LAN.
Use it instead of inline `Invoke-RestMethod` against the printer, and instead of
driving Prusa Connect through a browser.

**Prusa Connect (the cloud) has no documented public API for third parties.**
PrusaLink is the supported path, it is faster, and it works when the internet is
down. Do not try to script connect.prusa3d.com.

## A printer on an isolated network

A printer often sits on an IoT network the workstation cannot reach. Do not ask
for a firewall hole: **use Home Assistant as the bridge.** HA's PrusaLink
integration talks to the printer locally, so it is readable through `PwrHass`
with no network change:

```powershell
Get-HAState | Where-Object entity_id -match 'prusa_core_one'
```

Entities for a printer named `prusa_core_one` (confirmed 2026-10-11):

| Entity | What |
|---|---|
| `sensor.prusa_core_one` | state - `printing`, `idle`, … |
| `sensor.prusa_core_one_progress` | percent complete |
| `sensor.prusa_core_one_filename` | the running G-code file |
| `sensor.prusa_core_one_material` | loaded filament |
| `sensor.prusa_core_one_print_start` / `_print_finish` | timestamps |
| `sensor.prusa_core_one_print_speed` | speed override |
| `camera.prusa_core_one_preview` | preview image |
| `button.prusa_core_one_pause_job` / `_resume_job` / `_cancel_job` | control |

**The `button.*` entities move real hardware.** Treat them exactly like
`Stop-PrusaPrint` - never press one unless the user explicitly asks.

This module's cmdlets talk to PrusaLink **directly**, so they only work from a
host that can reach the printer; from anywhere else, go through HA.

## Commands

| Command | Description |
|---|---|
| `Connect-PrusaLink` | Store address + credentials, probe which auth works |
| `Get-PrusaStatus` | State, nozzle/bed temps, progress, time remaining |
| `Get-PrusaJob` | The loaded job: file, progress, elapsed |
| `Get-PrusaInfo` | Model, firmware, serial |
| `Send-PrusaFile` | Upload a .bgcode/.gcode - **does not start it** |
| `Start-PrusaPrint` | Start a file already on the printer |
| `Suspend-PrusaPrint` / `Resume-PrusaPrint` | Pause / resume |
| `Stop-PrusaPrint` | Cancel - not undoable |
| `Invoke-PrusaApi` | Raw request helper; everything else goes through it |

```powershell
# Values are on the printer: Settings -> Network -> PrusaLink
Connect-PrusaLink -BaseUrl 192.0.2.10 -ApiKey (Read-Host 'API key')
```

Config lands in `~/.pwrprusa/config.json` **in plaintext**, like PwrHass. Never
commit it, never echo it, never put the key in a URL query string.

## Authentication is not uniform - do not assume

Legacy `/api/*` endpoints take an `X-Api-Key` header. Prusa's own
`Prusa-Link-Web` repo documents `/api/v1/*` as **HTTP Digest**, yet field reports
have `X-Api-Key` working against v1 too, so it appears to vary by firmware.

`Connect-PrusaLink` therefore **probes** and records the mode that works, and
`Invoke-PrusaApi -AuthMode` overrides per call. If you add an endpoint and get a
401, try the other mode before assuming the path is wrong.

Corroborating (2026-10-11): HA's PrusaLink docs say v1 needs firmware **4.7.0+**
and that *"depending on the model, the password field may be labeled as an API
key"* - Prusa themselves blur the two. Community reports put v1 on Digest.
Probe; never hardcode.

HA's integration is **local HTTP to the printer, not cloud**. Prusa Connect is a
separate, printer-initiated outbound link and has nothing to do with HA -
blocking the printer's WAN access does not break Home Assistant.

Digest over plain http needs `-AllowUnencryptedAuthentication`;
`Invoke-PrusaApi` sets it automatically for `http://` targets. The printer does
not serve https, so this is unavoidable and fine on a LAN.

## Verified vs guessed endpoints

**Verified against Prusa's docs:** `GET /api/v1/status`, `GET /api/v1/job`.

**Not verified** - fix here, not at the call site, if they 404:
`/api/v1/files/{storage}/{path}` (upload and start), and the exact pause/resume
paths. The authority is `spec/openapi.yaml` in `prusa3d/Prusa-Link-Web`.

## Gotchas

- **`status` and `job` disagree.** A known firmware behaviour reports
  `ATTENTION` in `/status` while `/job` still says `PRINTING` or `PAUSED`. Treat
  **`Get-PrusaStatus` as authoritative** for what the machine is doing, and
  `Get-PrusaJob` for which file is loaded.
- **409 Conflict** means the printer is not in a state that allows the action -
  resuming something not paused, for instance. Not a bug.
- **There is no endpoint for answering printer dialogs.** If the machine is on a
  filament-change prompt, the API cannot dismiss it; someone has to walk over.
  (Prusa-Firmware-Buddy issue #5488 requests this.)
- **Idle printers 404 on `/api/v1/job`.** `Get-PrusaJob` swallows that and
  returns `$null` - not an error.

## Never start a print as a side effect

`Start-PrusaPrint`, `Stop-PrusaPrint`, `Suspend-` and `Resume-` are all
`ConfirmImpact = 'High'` and prompt by default. **Leave them that way.** They
heat a 250 °C nozzle and run an unattended machine. Upload is deliberately a
separate step from starting, so a script can stage a file without committing to a
print. Do not add `-Confirm:$false` to these in helper scripts.

See the `prusa-materials` skill for sheet and filament choices.
