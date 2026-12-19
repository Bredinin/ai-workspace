#requires -Version 5.1
[CmdletBinding(SupportsShouldProcess)]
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
    [string]$EldabaaRoot
)

$ErrorActionPreference = 'Stop'
# git diff возвращает 1 при наличии различий. Проверяем код завершения явно.
$PSNativeCommandUseErrorActionPreference = $false
. (Join-Path $PSScriptRoot 'targets.ps1')
. (Join-Path $PSScriptRoot 'comparison.ps1')
. (Join-Path $PSScriptRoot 'sync-plan.ps1')

function Assert-UnchangedFile([string]$Path, [string]$Expected) {
    Assert-SyncPath $Path
    if ((Get-WorkspaceHash $Path) -ne $Expected) {
        throw "Файл изменился после сравнения: $Path. Повтори проверку."
    }
}

function Write-SyncJson([string]$Path, $Data, [string]$PreviousHash = '') {
    $text = ConvertTo-Json -InputObject $Data -Depth 6
    $temp = "$Path.$([guid]::NewGuid().ToString('N')).tmp"
    try {
        [IO.File]::WriteAllText($temp, $text, [Text.UTF8Encoding]::new($false))
        Assert-UnchangedFile $Path $PreviousHash
        if ($PreviousHash) { [IO.File]::Replace($temp, $Path, [NullString]::Value) }
        else { [IO.File]::Move($temp, $Path) }
    } finally {
        if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) }
    }
}

function Install-WorkspaceFile($Entry) {
    $parent = Split-Path -Parent $Entry.Target
    Assert-SyncPath $parent
    [void][IO.Directory]::CreateDirectory($parent)
    $temp = Join-Path $parent ('.ai-workspace-' + [guid]::NewGuid().ToString('N') + '.tmp')
    try {
        # Подготовка в целевом каталоге позволяет заменить файл без частичной записи.
        [IO.File]::Copy($Entry.Source, $temp)
        Assert-UnchangedFile $temp $Entry.SourceHash
        Assert-UnchangedFile $Entry.Target $Entry.TargetHash
        if ($Entry.TargetHash) { [IO.File]::Replace($temp, $Entry.Target, [NullString]::Value) }
        else { [IO.File]::Move($temp, $Entry.Target) }
        Assert-UnchangedFile $Entry.Target $Entry.SourceHash
    } finally {
        if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) }
    }
}

function Save-WorkspaceBatch($Items, $History, $StatePath, $StateHash) {
    $store = Split-Path -Parent $StatePath
    $lockPath = Join-Path $store 'sync.lock'
    Assert-SyncPath $lockPath
    [void][IO.Directory]::CreateDirectory($store)
    $lock = [IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None')
    try {
        Assert-UnchangedFile $StatePath $StateHash
        foreach ($entry in $Items) {
            Assert-UnchangedFile $entry.Source $entry.SourceHash
            Assert-UnchangedFile $entry.Target $entry.TargetHash
        }

        # Сначала готовим и проверяем все копии. До этого рабочие файлы не меняются.
        $changes = @($Items | Where-Object Action -ne 'BASELINE')
        if ($changes.Count) {
            $run = (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N')
            $backup = Join-Path $store "backups/$run"
            Assert-SyncPath $backup
            [void][IO.Directory]::CreateDirectory($backup)
            Write-Output "Резервные копии: $backup"
            $index = 0
            $manifest = foreach ($entry in $changes) {
                $name = $null
                if ($entry.TargetHash) {
                    $name = '{0:D4}-{1}' -f (++$index), [IO.Path]::GetFileName($entry.Target)
                    $copy = Join-Path $backup $name
                    [IO.File]::Copy($entry.Target, $copy)
                    Assert-UnchangedFile $copy $entry.TargetHash
                }
                [pscustomobject]@{
                    Action = $entry.Action; Target = $entry.Target; Backup = $name
                    Before = $entry.TargetHash; After = $entry.SourceHash
                }
            }
            Write-SyncJson (Join-Path $backup 'manifest.json') @($manifest)
        }

        foreach ($entry in $Items) {
            Assert-UnchangedFile $entry.Source $entry.SourceHash
            $hash = $entry.TargetHash
            if ($entry.Action -eq 'BASELINE') {
                Assert-UnchangedFile $entry.Target $hash
            } else {
                Install-WorkspaceFile $entry
                $hash = $entry.SourceHash
                Write-Output "[APPLIED] $($entry.Target)"
            }
            $History[$entry.Target] = [pscustomobject]@{
                Source = $entry.Source; Target = $entry.Target
                SourceHash = $entry.SourceHash; TargetHash = $hash
            }
        }
        Write-SyncJson $StatePath @{ version = 1; files = @($History.Values | Sort-Object Target) } $StateHash
    } finally {
        $lock.Dispose()
    }
}

try {
    $config = Get-WorkspaceConfig -Overrides $PSBoundParameters
    if (!$Agent -and !$Project -and !$Scope -and !$All -and !$WhatIfPreference) { $Interactive = $true }
    $targets = @(Select-WorkspaceTargets -Config $config -Agent $Agent -Project $Project -Scope $Scope -All:$All -Interactive:$Interactive)
    if (!$targets.Count) { Write-Output 'Отменено.'; exit 0 }

    & (Join-Path $PSScriptRoot 'validate.ps1')
    if ($LASTEXITCODE -ne 0) { throw 'Исправь ошибки валидации перед синхронизацией.' }

    $statePath = Join-Path $config.Root '.sync/state.json'
    Assert-SyncPath $statePath
    $stateHash = Get-WorkspaceHash $statePath
    $history = Read-SyncHistory $statePath
    foreach ($area in $targets) {
        Assert-SyncDestination $area.Target $config.Root
        Write-Output "[$($area.Agents -join ', ')] $($area.Source) -> $($area.Target)"
    }
    $rows = @(Get-WorkspaceComparison $targets)
    $plan = @(Get-SyncPlan $rows $history $config.Root)
    foreach ($entry in $plan) {
        Write-Output "[$($entry.Action)] $($entry.Target)  $($entry.Reason)"
    }
    if ($plan.Action -contains 'ERROR') { throw 'Сравнение завершилось с ошибками.' }

    foreach ($entry in $plan) {
        if ($entry.Action -notin 'UPDATE', 'REVIEW', 'CONFLICT' -or !$entry.TargetHash) { continue }
        Write-Output "Изменения от рабочей копии к исходнику: $($entry.Target)"
        git --no-pager diff --no-index --no-ext-diff --no-textconv --ignore-cr-at-eol -- $entry.Target $entry.Source
        if ($LASTEXITCODE -notin 0, 1) { throw "Не удалось показать изменения: $($entry.Target)" }
        if ($entry.Action -eq 'REVIEW' -and !$WhatIfPreference) {
            $answer = Read-Host 'Заменить эту копию после резервирования? Введи ДА, Enter — пропустить, q — отменить всё'
            if ($answer -eq 'q') { Write-Output 'Отменено.'; exit 0 }
            if ($answer -eq 'ДА') { $entry.Action = 'UPDATE' }
        }
    }

    $items = @(Get-ApprovedSyncItems $plan)
    $skipped = @($plan | Where-Object { $_.Action -notin 'OK','LOCAL_ONLY','OBSOLETE' -and $_ -notin $items })
    foreach ($entry in $skipped) { Write-Output "[SKIP] $($entry.Target)" }
    $changes = @($items | Where-Object Action -ne 'BASELINE')
    foreach ($entry in $changes) { Write-Output "[ПЛАН $($entry.Action)] $($entry.Target)" }
    Write-Output "Запись файлов: $($changes.Count). Только учёт совпадений: $($items.Count - $changes.Count). Пропущено: $($skipped.Count)."
    if ($WhatIfPreference) { Write-Output 'Предпросмотр. Записи нет.' }
    elseif ($items.Count -and $PSCmdlet.ShouldProcess("Файлов: $($changes.Count), история: $statePath", 'Применить показанный план')) {
        if ((Read-Host 'Для применения плана введи ДА. Любой другой ответ отменит операцию') -ne 'ДА') {
            Write-Output 'Отменено.'
            exit 0
        }
        foreach ($area in $targets) {
            if (!(Test-Path -LiteralPath $area.Root -PathType Container)) {
                throw "Каталог стал недоступен: $($area.Root)"
            }
        }
        Save-WorkspaceBatch $items $history $statePath $stateHash
        Write-Output 'История синхронизации сохранена.'
    }
    if ($skipped.Count) { exit 1 }
    exit 0
} catch {
    Write-Output "[ERROR] $($_.Exception.Message)"
    exit 2
}
