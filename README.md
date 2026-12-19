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
| [csharp-formatting](skills/csharp-formatting/SKILL.md) | Пустые строки (`string.Empty`), разделение секций `switch` и перенос аргументов вызовов C# |
| [csharp-task-naming](skills/csharp-task-naming/SKILL.md) | Имена методов Task и семантика Immediately |
| [fluentvalidation-messages](skills/fluentvalidation-messages/SKILL.md) | Выбор стандартного сообщения или WithMessage |
| [handler-locks](skills/handler-locks/SKILL.md) | Блокировки в конкурирующих обработчиках |
| [http-handler-repositories](skills/http-handler-repositories/SKILL.md) | Границы доступа к БД в HTTP-обработчиках |
| [postgres-sql-migrations](skills/postgres-sql-migrations/SKILL.md) | SQL в миграциях FluentMigrator |
| [production-test-boundary](skills/production-test-boundary/SKILL.md) | Разделение продуктового и тестового кода |
| [typescript-if-formatting](skills/typescript-if-formatting/SKILL.md) | Оформление условий в TypeScript и Angular |
| [ui-accent-palette](skills/ui-accent-palette/SKILL.md) | Выбор акцентных цветов |

## Скиллы Neolant.DDRC

| Скилл | Когда использовать |
| --- | --- |
| [angular-server-pagination](projects/neolant-ddrc/skills/angular-server-pagination/SKILL.md) | Серверная пагинация в Angular и AG Grid |
| [http-request-validation](projects/neolant-ddrc/skills/http-request-validation/SKILL.md) | Валидация входящих запросов через FluentValidation |

## Как применять изменения

1. Правь исходник правила в этом репозитории. Для проектных исключений используй каталог соответствующего проекта.
2. Сравни изменения с активным файлом в целевом каталоге. Если там появились самостоятельные правки, сначала объедини их здесь.
3. Перенеси обновлённый файл или каталог скилла со всеми ресурсами в целевой каталог. Сохрани сторонние скиллы и системные файлы.
4. В новой сессии из корня проекта проверь доступность общих правил Workspaces, личных и проектных скиллов.

При переходе на новую структуру учти две замены. Правила `csharp-switch-spacing` вошли в `csharp-formatting`, а `csharp-guard-spacing` — в [инструкции ELDabaa-platform](projects/eldabaa-platform/AGENTS.md). Перед удалением старых копий сравни их с новыми источниками и сохрани локальные правки.

Синхронизация пока ручная. Изменения в ai-workspace и обновление через Git сами по себе не меняют действующие настройки Codex и рабочих проектов.
