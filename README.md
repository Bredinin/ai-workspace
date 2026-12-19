# ai-workspace
Personal AI development environment with reusable agent instructions, skills, MCP servers, hooks and automated setup across multiple AI coding agents and local inference engines.

## Где править правила

| Область | Источник в этом репозитории | Куда применять |
| --- | --- | --- |
| Работа над самим ai-workspace | [AGENTS.md](AGENTS.md) | Корень этого репозитория |
| Персональные инструкции | [global.md](instructions/global.md) | Codex — `~/.codex/AGENTS.md`, Strata — `~/.strata/data/agent/home/AGENTS.md` |
| Правила родительской папки проектов | [workspaces.md](instructions/workspaces.md) | `AGENTS.md` в папке Workspaces |
| Личные скиллы | [skills](skills/) | Codex — `~/.codex/skills/`, Strata — `~/.strata/data/skills/` |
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
./scripts/compare.ps1 -Interactive
```

[validate.ps1](scripts/validate.ps1) проверяет обязательные файлы, однострочные поля `name` и `description` в заголовках `SKILL.md`, совпадение имён с каталогами, уникальность и наличие инструкций. Также проверяет локальные ссылки README, регистрацию всех скиллов и доступность упоминаний вида `$skill-name` в инструкциях с учётом проекта. Проверка заголовков рассчитана на формат этого репозитория. Код выхода — `0` при успехе и `1` при ошибках.

Валидатор также проверяет конфигурацию, соответствие реестра каталогам проектов и конфликты путей. Рабочие копии для этого не нужны.

### Выбор целей

[compare.ps1](scripts/compare.ps1) без фильтров сравнивает личные файлы агента по умолчанию (Codex), правила Workspaces и все проекты. С ключом `-Interactive` выбери области, агентов и, если нужны проектные файлы, проекты. Введи номера через запятую. Enter принимает отмеченные пункты, `*` выбирает все, `q` отменяет сравнение. Для автоматического запуска используй фильтры или `-All`.

```powershell
# Личные инструкции и скиллы Strata
./scripts/compare.ps1 -Agent strata

# Только личные скиллы обоих агентов
./scripts/compare.ps1 -Agent codex,strata -Scope Skills

# Только проектные инструкции и скиллы DDRC
./scripts/compare.ps1 -Project neolant-ddrc

# Инструкции двух проектов без скиллов
./scripts/compare.ps1 -Project neolant-ddrc,eldabaa-platform -Scope ProjectInstructions

# Общие правила, личные скиллы и проектные файлы DDRC
./scripts/compare.ps1 -Agent codex,strata -Project neolant-ddrc -Scope Workspaces,Skills,Project

# Все включённые агенты и проекты, только различия
./scripts/compare.ps1 -All -DifferencesOnly
```

| Область `-Scope` | Что сравнивается |
| --- | --- |
| `Global` | Персональные инструкции агента |
| `Workspaces` | Общий файл в корне Workspaces |
| `Skills` | Личные скиллы агента |
| `ProjectInstructions` | Инструкции в корне проекта |
| `ProjectSkills` | Скиллы проекта |
| `Project` | Обе проектные области |

Без `-Scope` параметр `-Agent` выбирает личные файлы, `-Project` — проектные, вместе они выбирают обе группы. Явный `-Scope` задаёт точный состав. Для проектной области без `-Project` берутся все проекты. Один и тот же целевой путь с общим источником проверяется один раз.

### Результаты

Сравниваются инструкции и все файлы известных скиллов. Для текстовых правил различия CRLF и LF игнорируются. По двум версиям файла нельзя определить, какая из них новее.

| Статус | Значение |
| --- | --- |
| `OK` | Файлы совпадают |
| `MODIFIED` | Содержимое различается |
| `NEW` | Файл есть только в репозитории |
| `OBSOLETE` | Найден каталог заменённого скилла из списка `retired` соответствующего агента или проекта |
| `LOCAL_ONLY` | Только в рабочей копии есть дополнительный каталог скилла или файл внутри известного скилла |
| `ERROR` | Ошибка чтения, структуры или недоступный корневой каталог |

Код выхода сравнения — `0` при совпадении, `1` при различиях, `2` при ошибке. Скрипт пропускает каталоги скиллов, имена которых начинаются с точки, включая `.system`.

## Конфигурация

- [agents.json](config/agents.json) задаёт агента по умолчанию, домашние каталоги и относительные пути для пяти областей. Пути `global` и `skills` отсчитываются от каталога агента, `workspaces` — от Workspaces, остальные — от корня проекта.
- [projects.json](config/projects.json) связывает имена каталогов в `projects/` с рабочими проектами. По умолчанию Workspaces — родительский каталог репозитория.
- Для настроек компьютера скопируй [пример](config/workspace.example.json) в `config/workspace.local.json` и оставь только нужные переопределения. Этот файл исключён из Git. Относительный `workspacesRoot` отсчитывается от репозитория, а относительные пути проектов и домашних каталогов — от Workspaces. Значение `enabled: false` исключает агента из меню и `-All`. Если агент по умолчанию отключён, используется первый включённый.
- Разовые параметры `-WorkspacesRoot`, `-CodexHome`, `-StrataHome`, `-DdrcRoot` и `-EldabaaRoot` имеют приоритет над локальными настройками. Далее учитываются `CODEX_HOME` и `STRATA_HOME`, затем пути из реестров.

[targets.ps1](scripts/targets.ps1) формирует список источников и назначений для сравнения. Добавить проект можно через реестр и каталог с его инструкциями. Для агента с той же структурой Markdown достаточно новой записи в реестре агентов.

## Strata Desktop 0.2.29

Проверено по установленной версии [Strata](https://github.com/Niko1221/Strata). В режиме агента загрузчик рассматривает `AGENTS.md` и `CLAUDE.md`, а также локальные варианты `AGENTS.local.md` и `CLAUDE.local.md`. Общим проектным файлом выбран `AGENTS.md`. Файл Workspaces выше корня Git может не загружаться автоматически.

Личные правила в интерфейсе используют `data/agent/home/AGENTS.md` относительно каталога Strata. Для сравнения личных скиллов выбран каталог созданных в приложении скиллов `data/skills/<имя>/SKILL.md`. Импортированные через интерфейс скиллы могут храниться отдельно. Каталог `data/agent/skills-live` формирует сама Strata, он исключён из сравнения.

Агент поддерживает проектные каталоги `.agents/skills/` и `.dsh/skills/`. Для совместимости с Codex выбран первый. Загрузчик агента принимает `<имя>/SKILL.md` или отдельный файл `.md` с YAML-полями `name` и `description`. Интерфейс Strata может прочитать и `SKILL.md` без заголовка. В этом репозитории используется вариант с каталогом и обоими полями. Сравнение проверяет файлы на диске, включая дополнительные ресурсы, и не определяет, активирован ли скилл в приложении.

## Как применять изменения

1. Правь исходник правила в этом репозитории. Для проектных исключений используй каталог соответствующего проекта.
2. Сравни изменения с активным файлом в целевом каталоге. Если там появились самостоятельные правки, сначала объедини их здесь.
3. Перенеси обновлённый файл или каталог скилла со всеми ресурсами в целевой каталог. Сохрани сторонние скиллы и системные файлы.
4. В новой сессии из корня проекта проверь доступность общих правил Workspaces, личных и проектных скиллов.

Скилл `http-handler-repositories` переименован в `repositories`.

Правила `fluentvalidation-messages` вошли в `fluentvalidation`, `csharp-switch-spacing` — в `csharp-formatting`, а `csharp-guard-spacing` — в [инструкции ELDabaa-platform](projects/eldabaa-platform/AGENTS.md). Перед удалением старых копий сравни их с новыми источниками и сохрани локальные правки.

Синхронизация пока ручная. Изменения в ai-workspace и обновление через Git сами по себе не меняют настройки агентов и рабочих проектов.
