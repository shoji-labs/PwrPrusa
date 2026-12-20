function Resume-PrusaPrint {
    <#
    .SYNOPSIS
    Resume a paused print.

    .DESCRIPTION
    Wraps PUT /api/v1/job/{id}/resume.

    A 409 Conflict here usually means the printer is in ATTENTION rather than
    PAUSED - for example waiting on a filament-change dialog that only the
    physical screen can dismiss. The API has no endpoint for answering printer
    dialogs, so in that case you have to walk over to the machine.

    .PARAMETER JobId
    Job to resume. Defaults to the current one.

    .EXAMPLE
    Resume-PrusaPrint

    .LINK
    https://shoji-labs.github.io/docs/pwrprusa/resume-prusaprint
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High', HelpUri = 'https://shoji-labs.github.io/docs/pwrprusa/resume-prusaprint')]
    param([int]$JobId)

    if (-not $JobId) {
        $job = Get-PrusaJob
        if (-not $job) { Write-Error "No job is loaded."; return }
        $JobId = $job.Id
        Write-Verbose "Current job id is $JobId (state $($job.State))."
    }

    if ($PSCmdlet.ShouldProcess("job $JobId", "RESUME the print")) {
        Invoke-PrusaApi -Path "api/v1/job/$JobId/resume" -Method PUT
        Get-PrusaStatus
    }
}
