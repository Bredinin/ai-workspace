#requires -Version 5.1

# Локальная история индексируется полным путём назначения, включая каталог агента.
function Read-SyncHistory([string]$Path) {
    $files = @{}
    if (!(Test-Path -LiteralPath $Path)) { return $files }
    $data = Read-WorkspaceJson $Path
    if ($data.version -ne 1 -or $data.files -isnot [array]) {
        throw "Неизвестный формат истории $Path"
    }
    foreach ($entry in $data.files) {
        if (!$entry.Target -or !$entry.Source -or $files.ContainsKey($entry.Target) -or
            $entry.SourceHash -notmatch '^[a-f0-9]{64}$' -or $entry.TargetHash -notmatch '^[a-f0-9]{64}$') {
            throw "Повреждённая запись в $Path"
        }
        $files[$entry.Target] = $entry
    }
    return $files
}

function Assert-SyncPath([string]$Path) {
    # Не переходим по символическим ссылкам и точкам соединения.
    $current = [IO.Path]::GetFullPath($Path)
    while ($current) {
        if (Test-Path -LiteralPath $current) {
            $entry = Get-Item -LiteralPath $current -Force -ErrorAction Stop
            if ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                throw "Ссылка в пути синхронизации: $current"
            }
        }
        $current = [IO.Path]::GetDirectoryName($current)
    }
}

function Assert-SyncDestination([string]$Path, [string]$Repository) {
    $Path = [IO.Path]::GetFullPath($Path)
    $prefix = $Repository + [IO.Path]::DirectorySeparatorChar
    if ($Path -eq $Repository -or $Path.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase) -or
        $Path -match '[/\\]\.(git|system)([/\\]|$)') {
        throw "Недопустимое назначение: $Path"
    }
    Assert-SyncPath $Path
}

function Get-SyncDecision($Row, $Previous) {
    if ($Row.Status -eq 'OK') {
        if ($Previous.Source -eq $Row.Source -and $Previous.SourceHash -eq $Row.SourceHash -and
            $Previous.TargetHash -eq $Row.TargetHash) { return 'OK' }
        return 'BASELINE'
    }
    if ($Row.Status -notin 'NEW', 'MODIFIED') { return $Row.Status }
    if (!$Previous) {
        if ($Row.Status -eq 'NEW') { return 'NEW' }
        return 'REVIEW'
    }
    if ($Previous.Source -ne $Row.Source -or $Row.Status -eq 'NEW' -or
        $Previous.TargetHash -ne $Row.TargetHash) { return 'CONFLICT' }
    return 'UPDATE'
}

function Get-SyncPlan([object[]]$Rows, [hashtable]$History, [string]$Repository) {
    $seen = @{}
    foreach ($row in $Rows) {
        if ($row.Source) {
            if ($seen.ContainsKey($row.Target)) { throw "Повторное назначение: $($row.Target)" }
            $seen[$row.Target] = $true
            Assert-SyncPath $row.Source
            Assert-SyncDestination $row.Target $Repository
        }
        $previous = $History[$row.Target]
        $action = Get-SyncDecision $row $previous
        $reason = switch ($action) {
            BASELINE { 'совпадает, сохранить хеши' }
            REVIEW   { 'нет истории, нужна отдельная проверка' }
            CONFLICT {
                if (!$row.TargetHash) { 'рабочая копия удалена' }
                elseif ($previous.Source -ne $row.Source) { 'сменился источник' }
                elseif ($previous.SourceHash -ne $row.SourceHash) { 'изменены обе версии' }
                else { 'изменена рабочая копия' }
            }
            OBSOLETE { 'устаревший каталог, проверить вручную' }
            LOCAL_ONLY { 'оставить на месте' }
        }
        [pscustomobject]@{
            Action = $action; Reason = $reason; SkillDirectory = $row.SkillDirectory
            Source = $row.Source; Target = $row.Target
            SourceHash = $row.SourceHash; TargetHash = $row.TargetHash
        }
    }
}

function Get-ApprovedSyncItems([object[]]$Plan) {
    # Конфликт или отказ от одного файла блокирует весь скилл в этом назначении.
    $blocked = @{}
    foreach ($entry in $Plan) {
        if ($entry.SkillDirectory -and $entry.Action -in 'CONFLICT', 'REVIEW') {
            $blocked[$entry.SkillDirectory] = $true
        }
    }
    foreach ($entry in $Plan) {
        if ($entry.Action -notin 'NEW', 'UPDATE', 'BASELINE') { continue }
        if ($entry.SkillDirectory -and $blocked[$entry.SkillDirectory]) { continue }
        $entry
    }
}
