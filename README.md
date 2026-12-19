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
| C# в ELDabaa-platform | [csharp-guard-spacing](projects/eldabaa-platform/skills/csharp-guard-spacing/SKILL.md) | `.agents/skills/csharp-guard-spacing/` в ELDabaa-platform |

При первом импорте глобальный файл Codex был пуст. Правила Workspaces хранятся отдельно. Ссылки на код в инструкциях DDRC открываются из корня исходного проекта.

## Личные скиллы

| Скилл | Когда использовать |
| --- | --- |
| [csharp-switch-spacing](skills/csharp-switch-spacing/SKILL.md) | Разделение секций switch |
| [csharp-task-naming](skills/csharp-task-naming/SKILL.md) | Имена методов Task и семантика Immediately |
| [fluentvalidation-messages](skills/fluentvalidation-messages/SKILL.md) | Выбор стандартного сообщения или WithMessage |
| [handler-locks](skills/handler-locks/SKILL.md) | Блокировки в конкурирующих обработчиках |
| [http-handler-repositories](skills/http-handler-repositories/SKILL.md) | Границы доступа к БД в HTTP-обработчиках |
| [postgres-sql-migrations](skills/postgres-sql-migrations/SKILL.md) | SQL в миграциях FluentMigrator |
| [production-test-boundary](skills/production-test-boundary/SKILL.md) | Разделение продуктового и тестового кода |
| [typescript-if-formatting](skills/typescript-if-formatting/SKILL.md) | Оформление условий в TypeScript и Angular |
| [ui-accent-palette](skills/ui-accent-palette/SKILL.md) | Выбор акцентных цветов |

## Как применять изменения

1. Правь исходник правила в этом репозитории. Для проектных исключений используй каталог соответствующего проекта.
2. Сравни изменения с активным файлом в целевом каталоге. Если там появились самостоятельные правки, сначала объедини их здесь.
3. Перенеси обновлённый файл или каталог скилла со всеми ресурсами в целевой каталог. Сохрани сторонние скиллы и системные файлы.
4. Проверь применение в новой сессии агента в нужном проекте.

Синхронизация пока ручная. Изменения в ai-workspace и обновление через Git сами по себе не меняют действующие настройки Codex и рабочих проектов.
