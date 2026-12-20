function Get-PrusaStatus {
    <#
    .SYNOPSIS
    Current printer state, temperatures and job progress.

    .DESCRIPTION
    Wraps GET /api/v1/status, the endpoint PrusaLink's own web UI polls.

    Only the 'printer' object is guaranteed to be present in the response; the
    job, transfer, storage and camera sub-objects are optional and absent when
    idle. This cmdlet flattens the useful fields into one object and leaves the
    rest on .Raw, so a missing sub-object yields $null rather than an error.

    Returns an object (PwrPrusa.Status) so it can be filtered and piped; the
    table layout comes from PwrPrusa.format.ps1xml.

    .PARAMETER Raw
    Return the unflattened API response instead.

    .EXAMPLE
    Get-PrusaStatus

    .EXAMPLE
    # Poll until the print finishes
    while ((Get-PrusaStatus).State -eq 'PRINTING') { Start-Sleep 60 }

    .EXAMPLE
    Get-PrusaStatus -Raw | ConvertTo-Json -Depth 10

    .LINK
    https://shoji-labs.github.io/docs/pwrprusa/get-prusastatus
    #>
    [CmdletBinding(HelpUri = 'https://shoji-labs.github.io/docs/pwrprusa/get-prusastatus')]
    param([switch]$Raw)

    Write-Verbose "Requesting /api/v1/status."
    $r = Invoke-PrusaApi -Path 'api/v1/status'
    if (-not $r) { return }

    if ($Raw) { return $r }

    if (-not $r.printer) {
        Write-Warning "Response had no 'printer' object, which the spec requires. Returning it raw."
        return $r
    }

    $remain = $r.job.timeRemaining
    [pscustomobject]@{
        PSTypeName    = 'PwrPrusa.Status'
        State         = $r.printer.state
        NozzleTemp    = $r.printer.temp_nozzle
        NozzleTarget  = $r.printer.target_nozzle
        BedTemp       = $r.printer.temp_bed
        BedTarget     = $r.printer.target_bed
        Progress      = $r.job.progress
        TimeRemaining = if ($null -ne $remain) { [timespan]::FromSeconds($remain) } else { $null }
        TimePrinting  = if ($null -ne $r.job.timePrinting) { [timespan]::FromSeconds($r.job.timePrinting) } else { $null }
        JobId         = $r.job.id
        Flow          = $r.printer.flow
        Speed         = $r.printer.speed
        AxisZ         = $r.printer.axis_z
        Raw           = $r
    }
}
