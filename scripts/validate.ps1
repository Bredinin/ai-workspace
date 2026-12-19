#requires -Version 5.1
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$issues = [Collections.Generic.List[string]]::new()
$skills = @{}
$documents = @{}
$utf8 = [Text.UTF8Encoding]::new($false, $true)

. (Join-Path $PSScriptRoot 'targets.ps1')
try {
    $config = Get-WorkspaceConfig
    $null = Select-WorkspaceTargets -Config $config -All
    foreach ($id in $config.Projects.Keys) {
        if (!(Test-Path -LiteralPath (Join-Path $root "projects/$id/AGENTS.md") -PathType Leaf)) {
            $issues.Add("config/projects.json — нет projects/$id/AGENTS.md")
        }
    }
} catch {
    $issues.Add("Конфигурация — $($_.Exception.Message)")
}

function Read-WorkspaceDocument([string]$Path) {
    $file = Join-Path $root $Path
    if (!(Test-Path -LiteralPath $file -PathType Leaf)) {
        $issues.Add("$Path — файл не найден")
        return ''
    }
    $text = [IO.File]::ReadAllText($file, $utf8).Replace("`r`n", "`n")
    if (!$text.Trim() -and $Path -ne 'instructions/global.md') {
        $issues.Add("$Path — пустой файл")
    }
    return $text
}

function Test-SkillDocument([string]$Path, [string]$Folder, [string]$Project) {
    $text = Read-WorkspaceDocument $Path
    if (!$text.Trim()) { return }
    $documents[$Path] = $text
    if ($text -cnotmatch '(?s)\A---\n(.*?)\n---(?:\n|\z)(.*)') {
        $issues.Add("$Path — ожидается заголовок между строками ---")
        return
    }
    $header = $Matches[1]
    if (!$Matches[2].Trim()) {
        $issues.Add("$Path — нет инструкций после заголовка")
    }

    # Проверяем однострочные поля в формате, принятом в репозитории.
    $fields = @{}
    foreach ($key in 'name', 'description') {
        $rows = [regex]::Matches($header, "(?m)^$($key):(?:[ `t]+(.*))?$")
        if ($rows.Count -ne 1) {
            $issues.Add("$Path — поле $key должно встречаться ровно один раз и иметь значение")
            continue
        }
        $value = $rows[0].Groups[1].Value.Trim()
        if ($value -match '^([''"])(.*)\1$') {
            $value = $Matches[2].Trim()
        } elseif ($value -match '^[''"#>|&*!{\[]|:\s|:$|^(null|true|false|~|[0-9]+)$') {
            $issues.Add("$Path — проверь значение $key или заключи его в кавычки")
            continue
        }
        if (!$value) {
            $issues.Add("$Path — пустое поле $key")
            continue
        }
        $fields[$key] = $value
    }

    $name = $fields.name
    if ($name) {
        if ($name -cne $Folder -or $name.Length -gt 64 -or $name -cnotmatch '^[a-z0-9]+(-[a-z0-9]+)*$') {
            $issues.Add("$Path — недопустимое имя '$name' или имя не совпадает с каталогом '$Folder'")
        }
        if ($skills.ContainsKey($name)) {
            $issues.Add("$Path — имя '$name' уже используется в $($skills[$name].Path)")
        } else {
            $skills[$name] = @{ Path = $Path; Project = $Project }
        }
    }
    if ($fields.description.Length -gt 1024 -or $fields.description -match '[<>]|\[TODO:') {
        $issues.Add("$Path — проверь длину и содержимое description")
    }
}

$readme = Read-WorkspaceDocument 'README.md'
$links = @()
foreach ($link in [regex]::Matches($readme, '\[[^\]]*\]\(([^)]+)\)')) {
    $target = $link.Groups[1].Value.Split('#')[0]
    if (!$target -or $target -match '^[a-z]+:|^//') { continue }
    $target = [Uri]::UnescapeDataString($target) -replace '^\./', ''
    if (!(Test-Path -LiteralPath (Join-Path $root $target))) {
        $issues.Add("README.md — ссылка ведёт к отсутствующему пути '$target'")
    }
    $links += $target
}

foreach ($path in 'AGENTS.md', 'instructions/global.md', 'instructions/workspaces.md') {
    $documents[$path] = Read-WorkspaceDocument $path
}
$locations = @{ 'skills' = '' }
foreach ($project in Get-ChildItem -LiteralPath (Join-Path $root 'projects') -Directory) {
    if ($config -and $config.Projects.Keys -cnotcontains $project.Name) {
        $issues.Add("config/projects.json — отсутствует проект '$($project.Name)'")
    }
    $base = "projects/$($project.Name)"
    $documents["$base/AGENTS.md"] = Read-WorkspaceDocument "$base/AGENTS.md"
    if (Test-Path -LiteralPath (Join-Path $project.FullName 'skills')) {
        $locations["$base/skills"] = $project.Name
    }
}

foreach ($base in $locations.Keys) {
    foreach ($folder in Get-ChildItem -LiteralPath (Join-Path $root $base) -Directory) {
        if ($folder.Name.StartsWith('.')) { continue }
        $path = "$base/$($folder.Name)/SKILL.md"
        Test-SkillDocument $path $folder.Name $locations[$base]
        $metadata = "$base/$($folder.Name)/agents/openai.yaml"
        if (Test-Path -LiteralPath (Join-Path $root $metadata)) {
            $documents[$metadata] = Read-WorkspaceDocument $metadata
        }
        if ($links -cnotcontains $path) {
            $issues.Add("README.md — нет ссылки на $path")
        }
    }
}

# Проектные скиллы видны только в своём проекте. Примеры кода пропускаем.
foreach ($path in $documents.Keys) {
    $text = $documents[$path] -replace '(?ms)^```.*?^```[ \t]*$', ''
    foreach ($ref in [regex]::Matches($text, '(?<![\w$])\$([a-zA-Z0-9_-]+)')) {
        $name = $ref.Groups[1].Value
        $owner = $skills[$name].Project
        if ($skills.Keys -cnotcontains $name -or ($owner -and !$path.StartsWith("projects/$owner/"))) {
            $issues.Add("$path — скилл '$name' отсутствует или недоступен в этой области")
        }
    }
}

if ($issues.Count) {
    $issues | Sort-Object | ForEach-Object { Write-Output "[ERROR] $_" }
    Write-Output "Ошибок: $($issues.Count)"
    exit 1
}
Write-Output "[OK] Скиллов: $($skills.Count). Локальных ссылок README: $($links.Count)."
exit 0
