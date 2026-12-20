function Get-PrusaInfo {
    <#
    .SYNOPSIS
    Printer model, firmware and serial.

    .DESCRIPTION
    Wraps GET /api/v1/info. Static data - safe to call once and cache. Useful
    mainly to confirm which machine you are talking to and which firmware,
    since firmware version is what decides the auth scheme and which endpoints
    exist.

    .PARAMETER Raw
    Return the unflattened API response instead.

    .EXAMPLE
    Get-PrusaInfo

    .LINK
    https://shoji-labs.github.io/docs/pwrprusa/get-prusainfo
    #>
    [CmdletBinding(HelpUri = 'https://shoji-labs.github.io/docs/pwrprusa/get-prusainfo')]
    param([switch]$Raw)

    Write-Verbose "Requesting /api/v1/info."
    $r = Invoke-PrusaApi -Path 'api/v1/info'
    if (-not $r) { return }
    if ($Raw) { return $r }

    [pscustomobject]@{
        PSTypeName  = 'PwrPrusa.Info'
        Name        = $r.name
        Model       = $r.hostname ?? $r.name
        Firmware    = $r.firmware
        Serial      = $r.serial
        MinApiVer   = $r.min_extrusion_temp
        Raw         = $r
    }
}
