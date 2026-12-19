#requires -Version 5.1

# Функции строят список целей без чтения содержимого рабочих копий.
function Read-WorkspaceJson([string]$Path) {
    try {
        $data = Get-Content -LiteralPath $Path -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
        if ($data -isnot [pscustomobject]) { throw 'Ожидался объект JSON' }
        return $data
    } catch {
        throw "$Path — $($_.Exception.Message)"
    }
}

function Resolve-WorkspacePath([string]$Path, [string]$Base) {
    if (!$Path.Trim()) { throw 'Пустой путь в настройках' }
    if ($Path -match '^~[/\\]') {
        $Path = Join-Path $HOME $Path.Substring(2)
    } elseif ($Base -and ![IO.Path]::IsPathRooted($Path)) {
        $Path = Join-Path $Base $Path
    }
    return $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
}

function Get-WorkspaceConfig {
    param([System.Collections.IDictionary]$Overrides = @{})

    $root = Split-Path -Parent $PSScriptRoot
    $registry = Read-WorkspaceJson (Join-Path $root 'config/agents.json')
    $projects = Read-WorkspaceJson (Join-Path $root 'config/projects.json')
    $localPath = Join-Path $root 'config/workspace.local.json'
    $local = if (Test-Path -LiteralPath $localPath) { Read-WorkspaceJson $localPath } else { [pscustomobject]@{} }

    $WorkspacesRoot = $Overrides['WorkspacesRoot']
    if (!$WorkspacesRoot) {
        $WorkspacesRoot = if ($local.workspacesRoot) { Resolve-WorkspacePath $local.workspacesRoot $root } else { Split-Path -Parent $root }
    }
    $workspaces = Resolve-WorkspacePath $WorkspacesRoot
    $agents = [ordered]@{}
    $paths = [ordered]@{}
    $scopes = 'Global', 'Workspaces', 'Skills', 'ProjectInstructions', 'ProjectSkills'
    foreach ($entry in $registry.agents.PSObject.Properties) {
        $id = $entry.Name
        $agent = $entry.Value
        if ($id -cnotmatch '^[a-z0-9]+(-[a-z0-9]+)*$' -or !$agent.home) { throw "Некорректный агент '$id'" }
        foreach ($scope in $scopes) {
            $path = $agent.$scope
            if ($path -isnot [string] -or !$path.Trim() -or $path -match '(^[/\\]|:|(^|[/\\])\.\.?([/\\]|$))') {
                throw "Агент '$id' — проверь относительный путь $scope"
            }
        }
        $override = $local.agents.$id
        if ($null -ne $override.enabled -and $override.enabled -isnot [bool]) { throw "Проверь enabled для '$id'" }
        if ($override.enabled -eq $false) { continue }
        $directory = $override.home
        if (!$directory -and $agent.homeEnv) { $directory = [Environment]::GetEnvironmentVariable($agent.homeEnv) }
        if (!$directory) { $directory = $agent.home }
        $agent.home = if ($agent.homeParameter -and $Overrides[$agent.homeParameter]) {
            Resolve-WorkspacePath $Overrides[$agent.homeParameter]
        } else {
            Resolve-WorkspacePath $directory $workspaces
        }
        $agents[$id] = $agent
    }
    if (!$agents.Count) { throw 'Нет включённых агентов' }
    $default = $registry.defaultAgent
    if (!$registry.agents.PSObject.Properties[$default]) { throw "Неизвестный defaultAgent '$default'" }
    if (!$agents.Contains($default)) { $default = @($agents.Keys)[0] }

    foreach ($entry in $projects.PSObject.Properties) {
        $id = $entry.Name
        if ($id -cnotmatch '^[a-z0-9]+(-[a-z0-9]+)*$' -or !$entry.Value.path) { throw "Некорректный проект '$id'" }
        $path = $local.projects.$id
        if (!$path) { $path = $entry.Value.path }
        $parameter = $entry.Value.rootParameter
        $directory = if ($parameter -and $Overrides[$parameter]) {
            Resolve-WorkspacePath $Overrides[$parameter]
        } else {
            Resolve-WorkspacePath $path $workspaces
        }
        $paths[$id] = @{ Root = $directory; Retired = $entry.Value.retired }
    }
    foreach ($id in $local.agents.PSObject.Properties.Name) {
        if (!$registry.agents.PSObject.Properties[$id]) { throw "Неизвестный локальный агент '$id'" }
    }
    foreach ($id in $local.projects.PSObject.Properties.Name) {
        if (!$paths.Contains($id)) { throw "Неизвестный локальный проект '$id'" }
    }
    return @{
        Root = $root; Workspaces = $workspaces; Agents = $agents; DefaultAgent = $default
        Projects = $paths; Scopes = $scopes
    }
}

function Read-WorkspaceChoice([string]$Title, [string[]]$Items, [string[]]$Defaults, [hashtable]$Labels = @{}) {
    Write-Host "`n$Title"
    for ($i = 0; $i -lt $Items.Count; $i++) {
        $mark = if ($Items[$i] -in $Defaults) { 'x' } else { ' ' }
        $label = $Items[$i]
        if ($Labels[$label]) { $label = "$($Labels[$label]) ($label)" }
        Write-Host "  $($i + 1). [$mark] $label"
    }
    while ($true) {
        $answer = Read-Host 'Номера через запятую, Enter — отмеченные, * — все, q — отмена'
        if ($null -eq $answer -or $answer.Trim() -eq 'q') { return }
        if (!$answer.Trim()) { return $Defaults }
        if ($answer.Trim() -eq '*') { return $Items }
        $numbers = $answer.Trim() -split '[,\s]+'
        $invalid = $numbers | Where-Object { $_ -notmatch '^[1-9][0-9]{0,3}$' -or [int]$_ -gt $Items.Count }
        if ($null -eq $invalid) {
            return $numbers | Select-Object -Unique | ForEach-Object { $Items[([int]$_ - 1)] }
        }
        Write-Host 'Проверь номера пунктов.'
    }
}

function Select-WorkspaceTargets {
    param(
        [hashtable]$Config, [string[]]$Agent, [string[]]$Project, [string[]]$Scope,
        [switch]$All, [switch]$Interactive
    )

    if (($All -and $Interactive) -or (($All -or $Interactive) -and ($Agent -or $Project -or $Scope))) {
        throw 'Выбери один режим — -All, -Interactive или фильтры -Agent, -Project, -Scope'
    }
    if ($Interactive) {
        $Scope = @(Read-WorkspaceChoice 'Что сравнить' $Config.Scopes $Config.Scopes @{
            Global = 'Личные инструкции'
            Workspaces = 'Общие правила рабочей области'
            Skills = 'Личные скиллы'
            ProjectInstructions = 'Инструкции проектов'
            ProjectSkills = 'Скиллы проектов'
        })
        if (!$Scope) { return }
        $Agent = @(Read-WorkspaceChoice 'Агенты' $Config.Agents.Keys $Config.DefaultAgent)
        if (!$Agent) { return }
        if ($Scope -match '^Project') {
            $Project = @(Read-WorkspaceChoice 'Проекты' $Config.Projects.Keys $Config.Projects.Keys)
            if (!$Project) { return }
        }
    }
    # При запуске через powershell -File списки приходят одной строкой.
    if ($Agent) { $Agent = $Agent -split '\s*,\s*' }
    if ($Project) { $Project = $Project -split '\s*,\s*' }
    if ($Scope) { $Scope = $Scope -split '\s*,\s*' }
    if (!$Scope) {
        if (!$Agent -and !$Project) { $Scope = $Config.Scopes }
        if ($Agent) { $Scope += 'Global', 'Skills' }
        if ($Project) { $Scope += 'Project' }
    }
    if ($All) { $Agent = @($Config.Agents.Keys) }
    if (!$Agent) { $Agent = @($Config.DefaultAgent) }
    if ($Project -and !($Scope -match '^Project')) { throw 'Для -Project выбери хотя бы одну проектную область' }
    if (!$Project) { $Project = @($Config.Projects.Keys) }

    foreach ($id in $Agent) {
        if (!$Config.Agents.Contains($id)) { throw "Неизвестный или отключённый агент '$id'" }
    }
    foreach ($id in $Project) {
        if (!$Config.Projects.Contains($id)) { throw "Неизвестный проект '$id'" }
    }
    foreach ($item in $Scope) {
        if ($item -notin $Config.Scopes -and $item -ne 'Project') { throw "Неизвестная область '$item'" }
    }
    if ('Project' -in $Scope) { $Scope += 'ProjectInstructions', 'ProjectSkills' }

    # Берём написание имён из реестра, в том числе на файловых системах с учётом регистра.
    $Project = @($Config.Projects.Keys | Where-Object { $_ -in $Project })
    $targets = [ordered]@{}
    foreach ($id in $Agent) {
        $profile = $Config.Agents[$id]
        foreach ($item in $Config.Scopes) {
            if ($item -notin $Scope) { continue }
            $owners = if ($item -like 'Project*') { $Project } else { '' }
            foreach ($owner in $owners) {
                $retired = $null
                $base = $profile.home
                if ($owner) {
                    $base = $Config.Projects[$owner].Root
                    $retired = $Config.Projects[$owner].Retired
                }
                $source = switch ($item) {
                    Global              { 'instructions/global.md' }
                    Workspaces          { $base = $Config.Workspaces; 'instructions/workspaces.md' }
                    Skills              { $retired = $profile.retired; 'skills' }
                    ProjectInstructions { "projects/$owner/AGENTS.md" }
                    ProjectSkills       { "projects/$owner/skills" }
                }
                $target = [IO.Path]::GetFullPath((Join-Path $base $profile.$item))
                if ($targets.Contains($target)) {
                    $existing = $targets[$target]
                    if ($existing.Source -ne (Join-Path $Config.Root $source)) { throw "Разные источники для $target" }
                    if ($id -notin $existing.Agents) { $existing.Agents += $id }
                    continue
                }
                $targets[$target] = [pscustomobject]@{
                    Scope = $item; Agents = @($id); Project = $owner; Root = $base
                    Source = Join-Path $Config.Root $source
                    Target = $target; Retired = $retired
                }
            }
        }
    }
    return $targets.Values
}
