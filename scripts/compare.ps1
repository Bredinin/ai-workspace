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
$counts = [ordered]@{ OK = 0; MODIFIED = 0; NEW = 0; OBSOLETE = 0; LOCAL_ONLY = 0; ERROR = 0 }

function Write-Comparison([string]$Status, [string]$Path) {
    $counts[$Status]++
    if (!$DifferencesOnly -or $Status -ne 'OK') {
        Write-Output "[$Status] $Path"
    }
}

function Compare-WorkspaceFile([string]$Source, [string]$Target) {
    if (!(Test-Path -LiteralPath $Source -PathType Leaf)) {
        Write-Comparison ERROR "Отсутствует исходник $Source"
        return
    }
    if (!(Test-Path -LiteralPath $Target)) {
        Write-Comparison NEW $Target
        return
    }
    if (!(Test-Path -LiteralPath $Target -PathType Leaf)) {
        Write-Comparison ERROR "Ожидался файл $Target"
        return
    }

    # Текстовые правила сравниваем с учётом регистра, без различия CRLF и LF.
    if ([IO.Path]::GetExtension($Source) -in '.md', '.yaml', '.yml', '.txt', '.json', '.ps1', '.py') {
        $encoding = [Text.UTF8Encoding]::new($false, $true)
        $left = [IO.File]::ReadAllText($Source, $encoding).Replace("`r`n", "`n")
        $right = [IO.File]::ReadAllText($Target, $encoding).Replace("`r`n", "`n")
        $equal = $left.Equals($right)
    } else {
        $equal = (Get-FileHash -LiteralPath $Source).Hash -eq (Get-FileHash -LiteralPath $Target).Hash
    }
    if ($equal) { Write-Comparison OK $Target }
    else { Write-Comparison MODIFIED $Target }
}

function Get-SkillFiles([string]$Directory) {
    if (!(Test-Path -LiteralPath $Directory)) { return }
    $folder = Get-Item -LiteralPath $Directory -Force
    if (!$folder.PSIsContainer) { throw "Ожидался каталог $Directory" }
    foreach ($file in Get-ChildItem -LiteralPath $Directory -File -Force -Recurse) {
        $file.FullName.Substring($folder.FullName.Length + 1)
    }
}

function Compare-SkillDirectory([string]$Source, [string]$Target, [string[]]$Retired) {
    $known = @{}
    foreach ($path in $Source, $Target) {
        if (Test-Path -LiteralPath $path -PathType Leaf) { throw "Ожидался каталог $path" }
    }
    if (Test-Path -LiteralPath $Source) {
        foreach ($skill in Get-ChildItem -LiteralPath $Source -Directory) {
            if ($skill.Name.StartsWith('.')) { continue }
            $known[$skill.Name] = $true
            $installed = Join-Path $Target $skill.Name
            $files = @(Get-SkillFiles $skill.FullName)
            if ($files -cnotcontains 'SKILL.md') {
                Write-Comparison ERROR "Отсутствует SKILL.md в $($skill.FullName)"
                continue
            }
            foreach ($file in $files) {
                Compare-WorkspaceFile (Join-Path $skill.FullName $file) (Join-Path $installed $file)
            }
            foreach ($file in Get-SkillFiles $installed) {
                if ($files -notcontains $file) {
                    Write-Comparison LOCAL_ONLY (Join-Path $installed $file)
                }
            }
        }
    }

    # Не обходим содержимое сторонних и системных скиллов.
    if (!(Test-Path -LiteralPath $Target)) { return }
    foreach ($folder in Get-ChildItem -LiteralPath $Target -Directory -Force) {
        if ($folder.Name.StartsWith('.') -or $known.ContainsKey($folder.Name)) { continue }
        if ($folder.Name -in $Retired) { Write-Comparison OBSOLETE $folder.FullName }
        else { Write-Comparison LOCAL_ONLY $folder.FullName }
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

$unavailable = @{}
foreach ($item in $targets) {
    if ($unavailable[$item.Root]) { continue }
    try {
        if (!(Test-Path -LiteralPath $item.Root -PathType Container)) {
            $unavailable[$item.Root] = $true
            throw "Каталог недоступен: $($item.Root)"
        }
        if ($item.Scope -like '*Skills') {
            Compare-SkillDirectory $item.Source $item.Target $item.Retired
        } else {
            Compare-WorkspaceFile $item.Source $item.Target
        }
    } catch {
        Write-Comparison ERROR "$($item.Target) — $($_.Exception.Message)"
    }
}

Write-Output (($counts.Keys | ForEach-Object { "$_=$($counts[$_])" }) -join '  ')
if ($counts.ERROR) { exit 2 }
if ($counts.MODIFIED + $counts.NEW + $counts.OBSOLETE + $counts.LOCAL_ONLY) { exit 1 }
exit 0
