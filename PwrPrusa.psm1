$functions = @(
    'Connect-PrusaLink'
    'Invoke-PrusaApi'
    'Get-PrusaInfo'
    'Get-PrusaStatus'
    'Get-PrusaJob'
    'Send-PrusaFile'
    'Start-PrusaPrint'
    'Suspend-PrusaPrint'
    'Resume-PrusaPrint'
    'Stop-PrusaPrint'
)
foreach ($fn in $functions) { . "$PSScriptRoot\$fn.ps1" }
Export-ModuleMember -Function $functions
