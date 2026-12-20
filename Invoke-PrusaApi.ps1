function Invoke-PrusaApi {
    <#
    .SYNOPSIS
    Core request helper for the PrusaLink REST API on the printer itself.

    .DESCRIPTION
    Reads the saved config written by Connect-PrusaLink and issues an
    authenticated request against the printer on the local network. Every other
    PwrPrusa cmdlet goes through here, so authentication, timeouts and error
    shaping are defined once.

    AUTHENTICATION IS NOT UNIFORM ACROSS THE API. Prusa's own Prusa-Link-Web
    repository documents the /api/v1/* endpoints as HTTP Digest, while the
    legacy /api/* endpoints take an X-Api-Key header - and community reports
    have X-Api-Key working against v1 as well, which suggests it varies by
    firmware. Rather than guess, this function supports both and
    Connect-PrusaLink probes which one the printer actually accepts and records
    it. Pass -AuthMode to override for a single call.

    Digest over plain http needs -AllowUnencryptedAuthentication, which is set
    automatically for http:// targets. That is safe on a LAN and unavoidable:
    the printer does not serve https.

    .PARAMETER Path
    API path, with or without a leading slash. Example: 'api/v1/status'.

    .PARAMETER Method
    HTTP method. Defaults to GET.

    .PARAMETER Body
    Object serialised to JSON for PUT/POST. Ignored for GET.

    .PARAMETER InFile
    File to upload as the raw request body (used by Send-PrusaFile).

    .PARAMETER ContentType
    Overrides the request content type.

    .PARAMETER Headers
    Extra headers merged over the authentication headers.

    .PARAMETER AuthMode
    'ApiKey' or 'Digest'. Defaults to whatever Connect-PrusaLink recorded.

    .PARAMETER TimeoutSec
    Per-request timeout. Defaults to 20.

    .EXAMPLE
    Invoke-PrusaApi -Path 'api/v1/status'

    .EXAMPLE
    Invoke-PrusaApi -Path 'api/v1/job/42/pause' -Method PUT

    .LINK
    https://shoji-labs.github.io/docs/pwrprusa/invoke-prusaapi
    #>
    [CmdletBinding(HelpUri = 'https://shoji-labs.github.io/docs/pwrprusa/invoke-prusaapi')]
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string]$Path,

        [ValidateSet('GET', 'POST', 'PUT', 'DELETE')]
        [string]$Method = 'GET',

        $Body,

        [string]$InFile,

        [string]$ContentType,

        [hashtable]$Headers = @{},

        [ValidateSet('ApiKey', 'Digest')]
        [string]$AuthMode,

        [int]$TimeoutSec = 20
    )

    $cfg = Get-PwrPrusaConfig
    if (-not $cfg) {
        Write-Error "No PrusaLink config found. Run Connect-PrusaLink first."
        return
    }

    $uri = '{0}/{1}' -f $cfg.BaseUrl.TrimEnd('/'), $Path.TrimStart('/')
    $mode = if ($AuthMode) { $AuthMode } elseif ($cfg.AuthMode) { $cfg.AuthMode } else { 'ApiKey' }

    Write-Verbose "$Method $uri  (auth: $mode)"

    $params = @{
        Uri             = $uri
        Method          = $Method
        TimeoutSec      = $TimeoutSec
        Headers         = $Headers.Clone()
        ErrorAction     = 'Stop'
    }

    switch ($mode) {
        'ApiKey' {
            if (-not $cfg.ApiKey) { throw "AuthMode is ApiKey but no ApiKey is stored." }
            $params.Headers['X-Api-Key'] = $cfg.ApiKey
        }
        'Digest' {
            if (-not $cfg.Username) { throw "AuthMode is Digest but no Username is stored." }
            $sec  = ConvertTo-SecureString $cfg.Password -AsPlainText -Force
            $params.Credential = [pscredential]::new($cfg.Username, $sec)
            # The printer serves plain http; PowerShell refuses to send
            # credentials over an unencrypted channel unless told explicitly.
            if ($uri -like 'http://*') { $params.AllowUnencryptedAuthentication = $true }
        }
    }

    if ($InFile) {
        Write-Verbose "Uploading '$InFile' as the request body."
        $params.InFile = $InFile
        $params.ContentType = if ($ContentType) { $ContentType } else { 'application/octet-stream' }
    }
    elseif ($null -ne $Body) {
        $params.Body = if ($Body -is [string]) { $Body } else { $Body | ConvertTo-Json -Depth 10 }
        $params.ContentType = if ($ContentType) { $ContentType } else { 'application/json' }
    }

    try {
        Invoke-RestMethod @params
    }
    catch {
        $code = $null
        try { $code = [int]$_.Exception.Response.StatusCode } catch { }
        switch ($code) {
            401 { Write-Error "401 Unauthorized against '$uri'. The stored credentials were rejected - re-run Connect-PrusaLink, and note the printer may want the other auth mode (currently '$mode')." }
            404 { Write-Error "404 Not Found: '$uri'. That endpoint does not exist on this firmware." }
            409 { Write-Error "409 Conflict against '$uri'. The printer is not in a state that allows this - e.g. resuming a job that is not paused." }
            default {
                if ($code) { Write-Error "HTTP $code from '$uri': $($_.Exception.Message)" }
                else       { Write-Error "Could not reach '$uri': $($_.Exception.Message). Check the printer is on, reachable, and PrusaLink is enabled." }
            }
        }
    }
}

function Get-PwrPrusaConfig {
    # Internal. Not exported - the config shape is an implementation detail.
    [CmdletBinding()]
    param()

    $path = Join-Path $HOME '.pwrprusa/config.json'
    if (-not (Test-Path $path)) {
        Write-Verbose "No config at '$path'."
        return $null
    }
    Write-Verbose "Reading config from '$path'."
    Get-Content $path -Raw | ConvertFrom-Json
}
