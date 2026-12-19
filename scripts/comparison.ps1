#requires -Version 5.1

function New-ComparisonRow([string]$Status, [string]$Target, [string]$Source, [string]$SourceHash, [string]$TargetHash, [string]$SkillDirectory) {
    [pscustomobject]@{
        Status = $Status
        Target = $Target
        Source = $Source
        SourceHash = $SourceHash
        TargetHash = $TargetHash
        SkillDirectory = $SkillDirectory
    }
}

function Get-WorkspaceHash([string]$Path) {
    if (!(Test-Path -LiteralPath $Path)) { return '' }
    if (!(Test-Path -LiteralPath $Path -PathType Leaf)) { throw "Ожидался файл $Path" }
    $hash = (Get-FileHash -LiteralPath $Path -Algorithm SHA256 -ErrorAction Stop).Hash
    if (!$hash) { throw "Не удалось прочитать $Path" }
    return $hash
}

function Compare-WorkspaceFile([string]$Source, [string]$Target, [string]$SkillDirectory) {
    $sourceHash = Get-WorkspaceHash $Source
    if (!$sourceHash) { throw "Отсутствует исходник $Source" }
    $targetHash = Get-WorkspaceHash $Target
    if (!$targetHash) {
        New-ComparisonRow NEW $Target $Source $sourceHash '' $SkillDirectory
        return
    }

    $equal = $sourceHash -eq $targetHash
    if (!$equal -and [IO.Path]::GetExtension($Source) -in '.md', '.yaml', '.yml', '.txt', '.json', '.ps1', '.py') {
        $encoding = [Text.UTF8Encoding]::new($false, $true)
        $left = [IO.File]::ReadAllText($Source, $encoding).Replace("`r`n", "`n")
        $right = [IO.File]::ReadAllText($Target, $encoding).Replace("`r`n", "`n")
        $equal = $left.Equals($right)
    }
    $status = if ($equal) { 'OK' } else { 'MODIFIED' }
    New-ComparisonRow $status $Target $Source $sourceHash $targetHash $SkillDirectory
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
                New-ComparisonRow ERROR "Отсутствует SKILL.md в $($skill.FullName)"
                continue
            }
            foreach ($file in $files) {
                Compare-WorkspaceFile (Join-Path $skill.FullName $file) (Join-Path $installed $file) $installed
            }
            foreach ($file in Get-SkillFiles $installed) {
                if ($files -notcontains $file) {
                    New-ComparisonRow LOCAL_ONLY (Join-Path $installed $file)
                }
            }
        }
    }

    # Не обходим содержимое сторонних и системных скиллов.
    if (!(Test-Path -LiteralPath $Target)) { return }
    foreach ($folder in Get-ChildItem -LiteralPath $Target -Directory -Force) {
        if ($folder.Name.StartsWith('.') -or $known.ContainsKey($folder.Name)) { continue }
        if ($folder.Name -in $Retired) { New-ComparisonRow OBSOLETE $folder.FullName }
        else { New-ComparisonRow LOCAL_ONLY $folder.FullName }
    }
}

function Get-WorkspaceComparison([object[]]$Targets) {
    $unavailable = @{}
    foreach ($item in $Targets) {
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
            New-ComparisonRow ERROR "$($item.Target) — $($_.Exception.Message)"
        }
    }
}
