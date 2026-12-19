---
name: http-request-validation
description: Применяй при добавлении, изменении и проверке валидации входящих HTTP-запросов в Neolant.DDRC.Client.Application.Http и Neolant.DDRC.Client.Api.
---

# Валидация входящих HTTP-запросов в Neolant.DDRC

Используй FluentValidation. В `Neolant.DDRC.Client.Application.Http` размещай валидаторы рядом с обработчиками. Общие правила выноси в переиспользуемые валидаторы в `Common`.

Для моделей из тела запроса зарегистрированные валидаторы автоматически вызывает `RequestValidationFilter`. Не дублируй проверки в DTO, контроллерах и обработчиках.

## Примеры и фильтр от корня Neolant.DDRC

- Поиск задач — `Neolant.DDRC.Client.Application.Http/Receive/TaskSearchRequestValidator.cs`.
- Системный журнал — `Neolant.DDRC.Client.Application.Http/Logs/LogSystemSearchRequestValidator.cs`.
- Журнал аудита — `Neolant.DDRC.Client.Application.Http/Logs/LogAuditSearchRequestValidator.cs`.
- Вызов валидаторов — `Neolant.DDRC.Client.Api/RequestValidationFilter.cs`.
