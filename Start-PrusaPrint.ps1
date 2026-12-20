function Start-PrusaPrint {
    <#
    .SYNOPSIS
    Start printing a file that is already on the printer.

    .DESCRIPTION
    Wraps POST /api/v1/files/{storage}/{path}.

    THIS MOVES REAL HARDWARE. It heats a 250 C nozzle and runs the machine
    unattended, so ConfirmImpact is High: it prompts unless you pass
    -Confirm:$false or $ConfirmPreference is lowered. Keep it that way. Nothing
    in this module should start a print as a side effect of something else.

    Upload first with Send-PrusaFile; this does not take a local path.

    !! ENDPOINT SHAPE IS UNVERIFIED - see the note in Send-PrusaFile. !!

    .PARAMETER Name
    File on the printer to print.

    .PARAMETER Storage
    Storage holding it: 'usb' (default) or 'local'.

    .EXAMPLE
    Start-PrusaPrint drive-enclosure-base-left.bgcode

    .EXAMPLE
    Start-PrusaPrint part.bgcode -WhatIf

    .LINK
    https://shoji-labs.github.io/docs/pwrprusa/start-prusaprint
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High', HelpUri = 'https://shoji-labs.github.io/docs/pwrprusa/start-prusaprint')]
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [ValidateSet('usb', 'local')]
        [string]$Storage = 'usb'
    )

    $st = Get-PrusaStatus
    if ($st -and $st.State -in 'PRINTING', 'PAUSED', 'ATTENTION') {
        Write-Error "The printer is already $($st.State). Stop or finish that job first."
        return
    }
    if ($st) { Write-Verbose "Printer is $($st.State); clear to start." }

    if (-not $PSCmdlet.ShouldProcess("$Storage/$Name",
            "START PRINTING on the physical printer")) {
        return
    }

    Write-Verbose "POST api/v1/files/$Storage/$Name"
    $r = Invoke-PrusaApi -Path "api/v1/files/$Storage/$Name" -Method POST
    if ($r) { $r }

    Start-Sleep -Seconds 2
    Get-PrusaStatus
}
