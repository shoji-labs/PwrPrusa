function Stop-PrusaPrint {
    <#
    .SYNOPSIS
    Cancel the running print.

    .DESCRIPTION
    Wraps DELETE /api/v1/job/{id}.

    THIS IS NOT UNDOABLE. The print is abandoned and the filament already laid
    down is wasted; there is no resume-after-cancel. ConfirmImpact is High and
    should stay that way.

    .PARAMETER JobId
    Job to cancel. Defaults to the current one.

    .EXAMPLE
    Stop-PrusaPrint

    .EXAMPLE
    Stop-PrusaPrint -WhatIf

    .LINK
    https://shoji-labs.github.io/docs/pwrprusa/stop-prusaprint
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High', HelpUri = 'https://shoji-labs.github.io/docs/pwrprusa/stop-prusaprint')]
    param([int]$JobId)

    if (-not $JobId) {
        $job = Get-PrusaJob
        if (-not $job) { Write-Error "No job is running."; return }
        $JobId = $job.Id
        Write-Verbose "Current job id is $JobId ('$($job.File)', $($job.Progress)% done)."
    }

    if ($PSCmdlet.ShouldProcess("job $JobId", "CANCEL the print - this cannot be undone")) {
        Invoke-PrusaApi -Path "api/v1/job/$JobId" -Method DELETE
        Get-PrusaStatus
    }
}
