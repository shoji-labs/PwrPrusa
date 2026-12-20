function Connect-PrusaLink {
    <#
    .SYNOPSIS
    Persist the printer address and credentials, and probe which auth the
    firmware actually accepts.

    .DESCRIPTION
    Writes "$HOME/.pwrprusa/config.json" so the other PwrPrusa cmdlets can
    authenticate without prompting.

    PrusaLink's auth scheme is not consistent: the legacy /api/* endpoints take
    an X-Api-Key header, while Prusa's own Prusa-Link-Web repo documents
    /api/v1/* as HTTP Digest - and reports differ by firmware version. So
    rather than assume, this cmdlet tries whatever you supplied against
    /api/v1/status and records the mode that works. If you give both an API key
    and a username/password it tries the key first and falls back.

    The credentials are stored in PLAINTEXT, like PwrHass does. On Windows the
    file inherits the user-profile ACL; on Linux/macOS the directory and file
    are chmod-restricted. Do not commit this file anywhere.

    Find the values on the printer: Settings -> Network -> PrusaLink.

    .PARAMETER BaseUrl
    Printer address, with scheme. Example: 'http://192.0.2.10'. A bare IP or
    hostname is accepted and 'http://' is prepended.

    .PARAMETER ApiKey
    The PrusaLink API key, for X-Api-Key authentication.

    .PARAMETER Credential
    Username and password, for HTTP Digest authentication.

    .PARAMETER SkipProbe
    Save the config without testing it. Use when the printer is powered off.

    .EXAMPLE
    Connect-PrusaLink -BaseUrl 192.0.2.10 -ApiKey (Read-Host 'API key')

    .EXAMPLE
    Connect-PrusaLink -BaseUrl http://printer.example.com -Credential (Get-Credential maker)

    .LINK
    https://shoji-labs.github.io/docs/pwrprusa/connect-prusalink
    #>
    [CmdletBinding(HelpUri = 'https://shoji-labs.github.io/docs/pwrprusa/connect-prusalink')]
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$BaseUrl,

        [string]$ApiKey,

        [pscredential]$Credential,

        [switch]$SkipProbe
    )

    if (-not $ApiKey -and -not $Credential) {
        Write-Error "Supply -ApiKey, -Credential, or both. Both are on the printer under Settings -> Network -> PrusaLink."
        return
    }

    if ($BaseUrl -notmatch '^https?://') {
        Write-Verbose "No scheme on '$BaseUrl'; assuming http."
        $BaseUrl = "http://$BaseUrl"
    }
    $BaseUrl = $BaseUrl.TrimEnd('/')

    $dir = Join-Path $HOME '.pwrprusa'
    if (-not (Test-Path $dir)) {
        Write-Verbose "Creating config dir '$dir'."
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
        if ($IsLinux -or $IsMacOS) { & chmod 700 $dir }
    }

    $cfg = [pscustomobject]@{
        BaseUrl  = $BaseUrl
        ApiKey   = $ApiKey
        Username = if ($Credential) { $Credential.UserName } else { $null }
        Password = if ($Credential) { $Credential.GetNetworkCredential().Password } else { $null }
        AuthMode = if ($ApiKey) { 'ApiKey' } else { 'Digest' }
    }

    $path = Join-Path $dir 'config.json'
    Write-Verbose "Writing config to '$path'."
    $cfg | ConvertTo-Json | Set-Content -Path $path
    if ($IsLinux -or $IsMacOS) { & chmod 600 $path }

    if ($SkipProbe) {
        Write-Verbose "-SkipProbe given; not testing the connection."
        return $cfg | Select-Object BaseUrl, AuthMode
    }

    # Probe. Try the recorded mode, then the other one if credentials allow.
    $modes = @($cfg.AuthMode)
    if ($ApiKey -and $Credential) { $modes += 'Digest' }

    foreach ($mode in $modes) {
        Write-Verbose "Probing /api/v1/status with auth mode '$mode'."
        $r = Invoke-PrusaApi -Path 'api/v1/status' -AuthMode $mode -TimeoutSec 10 -ErrorAction SilentlyContinue
        if ($r) {
            if ($mode -ne $cfg.AuthMode) {
                Write-Warning "'$($cfg.AuthMode)' was rejected; '$mode' works. Saving '$mode'."
                $cfg.AuthMode = $mode
                $cfg | ConvertTo-Json | Set-Content -Path $path
            }
            Write-Verbose "Connected. Printer state: $($r.printer.state)"
            return [pscustomobject]@{
                BaseUrl  = $cfg.BaseUrl
                AuthMode = $cfg.AuthMode
                State    = $r.printer.state
                Config   = $path
            }
        }
    }

    Write-Warning "Config saved to '$path', but no auth mode succeeded against $BaseUrl/api/v1/status. Check the printer is on, PrusaLink is enabled, and the address is right. Nothing else will work until this does."
    $cfg | Select-Object BaseUrl, AuthMode
}
