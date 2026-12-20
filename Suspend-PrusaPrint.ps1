function Suspend-PrusaPrint {
    <#
    .SYNOPSIS
    Pause the running print.

    .DESCRIPTION
    Wraps PUT /api/v1/job/{id}/pause. The job id is taken from the printer if
    not supplied.

    Returns 409 Conflict if the printer is not in a state that can be paused;
    Invoke-PrusaApi translates that into a readable error.

    !! The exact pause/resume paths differ between sources - Prusa-Link-Web
    documents PUT/DELETE on /job/{id}/pause while field reports use
    /job/{id}/resume. If one 404s, check spec/openapi.yaml. !!

    .PARAMETER JobId
    Job to pause. Defaults to the current one.

    .EXAMPLE
    Suspend-PrusaPrint

    .LINK
    https://shoji-labs.github.io/docs/pwrprusa/suspend-prusaprint
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High', HelpUri = 'https://shoji-labs.github.io/docs/pwrprusa/suspend-prusaprint')]
    param([int]$JobId)

    if (-not $JobId) {
        $job = Get-PrusaJob
        if (-not $job) { Write-Error "No job is running."; return }
        $JobId = $job.Id
        Write-Verbose "Current job id is $JobId."
    }

    if ($PSCmdlet.ShouldProcess("job $JobId", "PAUSE the running print")) {
        Invoke-PrusaApi -Path "api/v1/job/$JobId/pause" -Method PUT
        Get-PrusaStatus
    }
}
