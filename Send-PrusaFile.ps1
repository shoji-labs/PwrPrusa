function Send-PrusaFile {
    <#
    .SYNOPSIS
    Upload a G-code file to the printer's storage.

    .DESCRIPTION
    Wraps PUT /api/v1/files/{storage}/{path}, sending the file as the raw
    request body.

    This UPLOADS ONLY - it does not start a print. Starting is a separate,
    deliberate step (Start-PrusaPrint) because it moves real hardware.

    !! ENDPOINT SHAPE IS UNVERIFIED !!
    The /api/v1/files/* paths were not confirmed against Prusa's OpenAPI spec
    when this module was written - only the v1 status/job endpoints were.
    If this 404s, read spec/openapi.yaml in the prusa3d/Prusa-Link-Web repo for
    the exact path and fix it here rather than working around it at the call
    site.

    .PARAMETER Path
    Local file to upload. .bgcode or .gcode.

    .PARAMETER Storage
    Target storage on the printer: 'usb' (default) or 'local'.

    .PARAMETER RemoteName
    Name to store it under. Defaults to the local file's name.

    .PARAMETER Overwrite
    Replace an existing file of the same name.

    .EXAMPLE
    Send-PrusaFile .\drive-enclosure-base-left.bgcode

    .EXAMPLE
    Send-PrusaFile .\part.bgcode -Storage local -RemoteName test.bgcode -Overwrite

    .LINK
    https://shoji-labs.github.io/docs/pwrprusa/send-prusafile
    #>
    [CmdletBinding(SupportsShouldProcess, HelpUri = 'https://shoji-labs.github.io/docs/pwrprusa/send-prusafile')]
    param(
        [Parameter(Mandatory, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('FullName')]
        [ValidateNotNullOrEmpty()]
        [string]$Path,

        [ValidateSet('usb', 'local')]
        [string]$Storage = 'usb',

        [string]$RemoteName,

        [switch]$Overwrite
    )

    process {
        Write-Verbose "Resolving '$Path'."
        $file = Get-Item -LiteralPath $Path -ErrorAction SilentlyContinue
        if (-not $file) {
            Write-Error "File not found: $Path"
            return
        }
        if ($file.Extension -notin '.gcode', '.bgcode') {
            Write-Warning "'$($file.Name)' is not .gcode or .bgcode. Uploading anyway; the printer will probably reject it."
        }

        $name = if ($RemoteName) { $RemoteName } else { $file.Name }
        $target = "api/v1/files/$Storage/$name"

        if (-not $PSCmdlet.ShouldProcess("$Storage/$name on the printer",
                "Upload $('{0:N0}' -f $file.Length) bytes from '$($file.Name)'")) {
            return
        }

        $headers = @{}
        if ($Overwrite) {
            Write-Verbose "Overwrite requested."
            $headers['Overwrite'] = '?1'
        }

        Write-Verbose "PUT $target  ($('{0:N0}' -f $file.Length) bytes)"
        $r = Invoke-PrusaApi -Path $target -Method PUT -InFile $file.FullName `
                             -Headers $headers -TimeoutSec 300
        if ($r) {
            [pscustomobject]@{
                PSTypeName = 'PwrPrusa.File'
                Name       = $name
                Storage    = $Storage
                SizeBytes  = $file.Length
                Source     = $file.FullName
                Raw        = $r
            }
        }
    }
}
