# ai-workspace
Personal AI development environment with reusable agent instructions, skills, MCP servers, hooks and automated setup across multiple AI coding agents and local inference engines.

## Где править правила

| Область | Источник в этом репозитории | Куда применять |
| --- | --- | --- |
| Работа над самим ai-workspace | [AGENTS.md](AGENTS.md) | Корень этого репозитория |
| Персональные инструкции Codex | [global.md](instructions/global.md) | `~/.codex/AGENTS.md` |
| Правила родительской папки проектов | [workspaces.md](instructions/workspaces.md) | `AGENTS.md` в папке Workspaces |
| Личные скиллы | [skills](skills/) | Соответствующие каталоги в `~/.codex/skills/` |
| Neolant.DDRC | [AGENTS.md](projects/neolant-ddrc/AGENTS.md) | Корень Neolant.DDRC |
| ELDabaa-platform | [AGENTS.md](projects/eldabaa-platform/AGENTS.md) | Корень ELDabaa-platform |
| Проектные скиллы Neolant.DDRC | [skills](projects/neolant-ddrc/skills/) | `.agents/skills/` в корне Neolant.DDRC |

При первом импорте глобальный файл Codex был пуст. Общие правила проектов хранятся в [workspaces.md](instructions/workspaces.md). Проектные инструкции дополняют их. Пути к исходному коду в скиллах DDRC отсчитываются от корня Neolant.DDRC.

## Личные скиллы

| Скилл | Когда использовать |
| --- | --- |
| [csharp-dependency-injection](skills/csharp-dependency-injection/SKILL.md) | Регистрация зависимостей через `ServiceCollectionExtensions` и внедрение через конструктор |
| [csharp-formatting](skills/csharp-formatting/SKILL.md) | Пустые строки (`string.Empty`), оформление операторов и выражений `switch`, перенос аргументов вызовов C# |
| [csharp-task-naming](skills/csharp-task-naming/SKILL.md) | Имена методов Task и семантика Immediately |
| [fluentvalidation](skills/fluentvalidation/SKILL.md) | Валидация запроса, бизнес-проверки в обработчике и выбор сообщений FluentValidation |
| [handler-locks](skills/handler-locks/SKILL.md) | Блокировки в конкурирующих обработчиках |
| [postgres-sql-migrations](skills/postgres-sql-migrations/SKILL.md) | SQL в миграциях FluentMigrator |
| [production-test-boundary](skills/production-test-boundary/SKILL.md) | Разделение продуктового и тестового кода |
| [repositories](skills/repositories/SKILL.md) | Обязательный доступ к БД через репозитории без бизнес-логики |
| [typescript-if-formatting](skills/typescript-if-formatting/SKILL.md) | Оформление условий в TypeScript и Angular |
| [ui-accent-palette](skills/ui-accent-palette/SKILL.md) | Выбор акцентных цветов |

## Скиллы Neolant.DDRC

| Скилл | Когда использовать |
| --- | --- |
| [angular-server-pagination](projects/neolant-ddrc/skills/angular-server-pagination/SKILL.md) | Серверная пагинация в Angular и AG Grid |
| [http-request-validation](projects/neolant-ddrc/skills/http-request-validation/SKILL.md) | Валидация входящих запросов через FluentValidation |

## Проверка и сравнение

Оба скрипта только читают файлы и работают в Windows PowerShell 5.1 и PowerShell 7 без дополнительных модулей. Запускай их из корня репозитория.

```powershell
./scripts/validate.ps1
./scripts/compare.ps1 -DifferencesOnly
```

[validate.ps1](scripts/validate.ps1) проверяет обязательные файлы, однострочные поля `name` и `description` в заголовках `SKILL.md`, совпадение имён с каталогами, уникальность и наличие инструкций. Также проверяет локальные ссылки README, регистрацию всех скиллов и доступность упоминаний вида `$skill-name` в инструкциях с учётом проекта. Проверка заголовков рассчитана на формат этого репозитория. Код выхода — `0` при успехе и `1` при ошибках.

[compare.ps1](scripts/compare.ps1) сравнивает инструкции и все файлы известных скиллов с рабочими копиями. Убери `-DifferencesOnly`, чтобы увидеть и совпадения. Для текстовых правил различия CRLF и LF игнорируются. По двум версиям файла нельзя определить, какая из них новее.

| Статус | Значение |
| --- | --- |
| `OK` | Файлы совпадают |
| `MODIFIED` | Содержимое различается |
| `NEW` | Файл есть только в репозитории |
| `OBSOLETE` | Найден каталог одного из двух заменённых скиллов, перечисленных ниже |
| `LOCAL_ONLY` | Только в рабочей копии есть дополнительный каталог скилла или файл внутри известного скилла |
| `ERROR` | Ошибка чтения, структуры или недоступный корневой каталог |

Код выхода сравнения — `0` при совпадении, `1` при различиях, `2` при ошибке. Скрипт пропускает каталоги скиллов, имена которых начинаются с точки, включая `.system`.

По умолчанию `-WorkspacesRoot` указывает на родительский каталог этого репозитория, `-CodexHome` берётся из `CODEX_HOME` или `~/.codex`. Скрипт ищет проекты в `DD-RadCalc-IT/Neolant.DDRC` и `ELDabaa-platform` относительно Workspaces. Другие пути можно передать через `-DdrcRoot` и `-EldabaaRoot`.

## Как применять изменения

1. Правь исходник правила в этом репозитории. Для проектных исключений используй каталог соответствующего проекта.
2. Сравни изменения с активным файлом в целевом каталоге. Если там появились самостоятельные правки, сначала объедини их здесь.
3. Перенеси обновлённый файл или каталог скилла со всеми ресурсами в целевой каталог. Сохрани сторонние скиллы и системные файлы.
4. В новой сессии из корня проекта проверь доступность общих правил Workspaces, личных и проектных скиллов.

Скилл `http-handler-repositories` переименован в `repositories`.

Правила `fluentvalidation-messages` вошли в `fluentvalidation`, `csharp-switch-spacing` — в `csharp-formatting`, а `csharp-guard-spacing` — в [инструкции ELDabaa-platform](projects/eldabaa-platform/AGENTS.md). Перед удалением старых копий сравни их с новыми источниками и сохрани локальные правки.

Синхронизация пока ручная. Изменения в ai-workspace и обновление через Git сами по себе не меняют действующие настройки Codex и рабочих проектов.
