function Read-WorkspaceNumbers([string]$Title, [string[]]$Items, [string[]]$Defaults, [hashtable]$Labels = @{}) {
    Write-Host "`n$Title"
    for ($i = 0; $i -lt $Items.Count; $i++) {
        $mark = if ($Items[$i] -in $Defaults) { 'x' } else { ' ' }
        $label = $Items[$i]
        if ($Labels[$label]) { $label = $Labels[$label] }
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

function New-WorkspacePage([string]$Title, [string[]]$Items, [string[]]$Defaults, [hashtable]$Labels = @{}) {
    @{
        Title = $Title
        Items = $Items
        Selected = $Defaults
        Labels = $Labels
        Cursor = 0
    }
}

function Update-WorkspacePage($Page, [ConsoleKeyInfo]$Key) {
    $count = $Page.Items.Count
    # Некоторые терминалы передают буквы только через KeyChar.
    $name = $Key.Key.ToString()
    if ($Key.KeyChar -in 'a', 'A', 'ф', 'Ф') { $name = 'A' }
    if ($Key.KeyChar -in 'q', 'Q', 'й', 'Й') { $name = 'Q' }
    switch ($name) {
        UpArrow   { $Page.Cursor = ($Page.Cursor + $count - 1) % $count }
        DownArrow { $Page.Cursor = ($Page.Cursor + 1) % $count }
        Spacebar  {
            $item = $Page.Items[$Page.Cursor]
            if ($item -in $Page.Selected) {
                $Page.Selected = @($Page.Selected -ne $item)
            } else {
                $Page.Selected = @($Page.Items | Where-Object { $_ -eq $item -or $_ -in $Page.Selected })
            }
        }
        A {
            if ($Page.Selected.Count -eq $count) { $Page.Selected = @() }
            else { $Page.Selected = $Page.Items }
        }
        Enter  { if ($Page.Selected.Count) { return 'Next' } }
        Escape { return 'Back' }
        Q      { return 'Cancel' }
    }
}

function Get-WorkspaceMenuLines($Page, [int]$Step, [int]$Rows) {
    "$($Step + 1). $($Page.Title)   ($($Page.Selected.Count)/$($Page.Items.Count))"
    $first = [Math]::Max(0, $Page.Cursor - $Rows + 1)
    for ($i = $first; $i -lt $first + $Rows; $i++) {
        if ($i -ge $Page.Items.Count) { ''; continue }
        $item = $Page.Items[$i]
        $pointer = if ($i -eq $Page.Cursor) { '>' } else { ' ' }
        $mark = if ($item -in $Page.Selected) { 'x' } else { ' ' }
        $label = if ($Page.Labels[$item]) { $Page.Labels[$item] } else { $item }
        "$pointer [$mark] $label"
    }
    '↑ ↓  Выбор    Пробел  Отметить    A  Все / снять все'
    if (!$Page.Selected.Count) { 'Отметь хотя бы один пункт.   Q  Отмена' }
    elseif ($Step -eq 0) { 'Enter  Далее    Esc  Отмена' }
    else { 'Enter  Подтвердить    Esc  Назад    Q  Отмена' }
}

function Read-WorkspaceMenu($Config) {
    $pages = @(
        New-WorkspacePage 'Файлы и каталоги' $Config.Scopes $Config.Scopes @{
            Global =              'Global AGENTS.md     ← instructions/global.md'
            Workspaces =          'Workspaces/AGENTS.md ← instructions/workspaces.md'
            Skills =              'Skills               ← skills/'
            ProjectInstructions = 'Project AGENTS.md    ← projects/<id>/AGENTS.md'
            ProjectSkills =       'Project Skills       ← projects/<id>/skills/'
        }
        New-WorkspacePage 'Агенты' $Config.Agents.Keys $Config.DefaultAgent
        New-WorkspacePage 'Проекты' $Config.Projects.Keys $Config.Projects.Keys
    )
    $keyboard = ![Console]::IsInputRedirected -and ![Console]::IsOutputRedirected -and
        [Console]::WindowWidth -ge 56 -and [Console]::WindowHeight -ge 6
    $step = 0
    if ($keyboard) {
        # Резервируем место один раз, включая свободную строку под меню.
        $maxItems = ($pages | ForEach-Object { $_.Items.Count } | Measure-Object -Maximum).Maximum
        $rows = [Math]::Min([Console]::WindowHeight - 5, [int]$maxItems)
        $height = $rows + 3
        # В Windows PowerShell вывод через хост сохраняет кириллицу при любой кодовой странице консоли.
        $Host.UI.Write("`n" * ($height + 1))
        $top = [Console]::CursorTop - $height
        $previous = [string[]]::new($height)
    }
    try {
        while ($step -lt $pages.Count) {
            $page = $pages[$step]
            if (!$page.Items.Count) { throw "Нет доступных пунктов в разделе «$($page.Title)»" }
            if ($keyboard) {
                $width = [Console]::WindowWidth - 1
                $lines = @(Get-WorkspaceMenuLines $page $step $rows)
                for ($i = 0; $i -lt $height; $i++) {
                    $line = $lines[$i].PadRight($width).Substring(0, $width)
                    if ($line -ceq $previous[$i]) { continue }
                    [Console]::SetCursorPosition(0, $top + $i)
                    $Host.UI.Write($line)
                    $previous[$i] = $line
                }
                [Console]::SetCursorPosition(3, $top + 1 + [Math]::Min($page.Cursor, $rows - 1))
                $action = Update-WorkspacePage $page ([Console]::ReadKey($true))
                if ($action -eq 'Cancel') { return }
                if ($action -eq 'Back') {
                    if ($step -eq 0) { return }
                    $step--
                    continue
                }
                if ($action -ne 'Next') { continue }
            } else {
                $page.Selected = @(Read-WorkspaceNumbers $page.Title $page.Items $page.Selected $page.Labels)
                if (!$page.Selected.Count) { return }
            }
            $step++
            if ($step -eq 2 -and !($pages[0].Selected -match '^Project')) { break }
        }
    } finally {
        if ($keyboard) { [Console]::SetCursorPosition(0, $top + $height) }
    }
    $selection = @{ Scope = $pages[0].Selected; Agent = $pages[1].Selected }
    if ($step -eq 3) { $selection.Project = $pages[2].Selected }
    return $selection
}
