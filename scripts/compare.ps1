#requires -Version 5.1
[CmdletBinding()]
param(
    [string[]]$Agent,
    [string[]]$Project,
    [string[]]$Scope,
    [switch]$All,
    [switch]$Interactive,
    [string]$WorkspacesRoot,
    [string]$CodexHome,
    [string]$StrataHome,
    [string]$DdrcRoot,
    [string]$EldabaaRoot,
    [switch]$DifferencesOnly
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'targets.ps1')
. (Join-Path $PSScriptRoot 'comparison.ps1')
$counts = [ordered]@{ OK = 0; MODIFIED = 0; NEW = 0; OBSOLETE = 0; LOCAL_ONLY = 0; ERROR = 0 }

function Write-Comparison([string]$Status, [string]$Path) {
    $counts[$Status]++
    if (!$DifferencesOnly -or $Status -ne 'OK') {
        Write-Output "[$Status] $Path"
    }
}

try {
    $config = Get-WorkspaceConfig -Overrides $PSBoundParameters
    $targets = @(Select-WorkspaceTargets -Config $config -Agent $Agent -Project $Project -Scope $Scope -All:$All -Interactive:$Interactive)
    if (!$targets.Count) {
        Write-Output 'Сравнение отменено.'
        exit 0
    }
} catch {
    Write-Comparison ERROR $_.Exception.Message
    exit 2
}

foreach ($row in Get-WorkspaceComparison $targets) {
    Write-Comparison $row.Status $row.Target
}

Write-Output (($counts.Keys | ForEach-Object { "$_=$($counts[$_])" }) -join '  ')
if ($counts.ERROR) { exit 2 }
if ($counts.MODIFIED + $counts.NEW + $counts.OBSOLETE + $counts.LOCAL_ONLY) { exit 1 }
exit 0
