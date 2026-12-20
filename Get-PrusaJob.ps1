function Get-PrusaJob {
    <#
    .SYNOPSIS
    The job currently loaded on the printer, if any.

    .DESCRIPTION
    Wraps GET /api/v1/job.

    NOTE: /api/v1/job and /api/v1/status can disagree. A known firmware
    behaviour has status reporting the printer in ATTENTION while job still
    reports PRINTING or PAUSED. Treat Get-PrusaStatus as authoritative for
    "what is the machine doing" and this cmdlet for "what file is loaded".

    Returns nothing when the printer is idle - that is a 404 from the API, not
    an error worth surfacing, so it is swallowed and $null returned.

    .PARAMETER Raw
    Return the unflattened API response instead.

    .EXAMPLE
    Get-PrusaJob

    .EXAMPLE
    (Get-PrusaJob).File

    .LINK
    https://shoji-labs.github.io/docs/pwrprusa/get-prusajob
    #>
    [CmdletBinding(HelpUri = 'https://shoji-labs.github.io/docs/pwrprusa/get-prusajob')]
    param([switch]$Raw)

    Write-Verbose "Requesting /api/v1/job."
    $r = Invoke-PrusaApi -Path 'api/v1/job' -ErrorAction SilentlyContinue
    if (-not $r) {
        Write-Verbose "No job reported - the printer is idle."
        return
    }

    if ($Raw) { return $r }

    [pscustomobject]@{
        PSTypeName    = 'PwrPrusa.Job'
        Id            = $r.id
        State         = $r.state
        Progress      = $r.progress
        File          = $r.file.display_name ?? $r.file.name
        FilePath      = $r.file.path
        SizeBytes     = $r.file.size
        TimeRemaining = if ($null -ne $r.time_remaining) { [timespan]::FromSeconds($r.time_remaining) } else { $null }
        TimePrinting  = if ($null -ne $r.time_printing)  { [timespan]::FromSeconds($r.time_printing) }  else { $null }
        Raw           = $r
    }
}
