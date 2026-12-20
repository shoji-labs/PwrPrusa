# PwrPrusa

A PrusaLink client for PowerShell: query and control an Original Prusa printer over the local
network.

**Documentation:** [shoji-labs.github.io/docs/pwrprusa](https://shoji-labs.github.io/docs/pwrprusa/).
`Get-Help <command> -Online` opens a command's page.

## Install

```powershell
Install-PSResource PwrPrusa
```

Windows, macOS and Linux.

## Use

```powershell
# Once: store the printer's address and API key, and find which authentication the firmware accepts.
Connect-PrusaLink -BaseUrl 192.0.2.10 -ApiKey (Read-Host 'API key')

Get-PrusaInfo                           # model, firmware, serial
Get-PrusaStatus                         # state, temperatures, job progress
Send-PrusaFile .\part.bgcode            # upload to the printer's storage
Start-PrusaPrint part.bgcode
Suspend-PrusaPrint; Resume-PrusaPrint
```

## Commands

| Command | What it does |
|---|---|
| [`Connect-PrusaLink`](https://shoji-labs.github.io/docs/pwrprusa/connect-prusalink) | Stores the printer address and credentials, and probes which authentication the firmware accepts |
| [`Get-PrusaInfo`](https://shoji-labs.github.io/docs/pwrprusa/get-prusainfo) | Printer model, firmware and serial |
| [`Get-PrusaStatus`](https://shoji-labs.github.io/docs/pwrprusa/get-prusastatus) | Current state, temperatures and job progress |
| [`Get-PrusaJob`](https://shoji-labs.github.io/docs/pwrprusa/get-prusajob) | The job currently loaded on the printer, if any |
| [`Send-PrusaFile`](https://shoji-labs.github.io/docs/pwrprusa/send-prusafile) | Uploads a G-code file to the printer's storage |
| [`Start-PrusaPrint`](https://shoji-labs.github.io/docs/pwrprusa/start-prusaprint) | Starts printing a file that is already on the printer |
| [`Suspend-PrusaPrint`](https://shoji-labs.github.io/docs/pwrprusa/suspend-prusaprint) | Pauses the running print |
| [`Resume-PrusaPrint`](https://shoji-labs.github.io/docs/pwrprusa/resume-prusaprint) | Resumes a paused print |
| [`Stop-PrusaPrint`](https://shoji-labs.github.io/docs/pwrprusa/stop-prusaprint) | Cancels the running print |
| [`Invoke-PrusaApi`](https://shoji-labs.github.io/docs/pwrprusa/invoke-prusaapi) | Calls any PrusaLink REST endpoint on the printer |

## License

MIT
