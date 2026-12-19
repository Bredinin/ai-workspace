---
name: http-controllers
description: Применяй при создании, изменении и ревью HTTP-контроллеров Neolant.DDRC для выбора способа внедрения обработчика и возврата результата из метода контроллера.
---

# HTTP-контроллеры Neolant.DDRC

## Внедрение обработчика

Если обработчик нужен только одному методу контроллера, запрашивай его интерфейс первым параметром этого метода с атрибутом `[FromServices]`. Для одного обработчика используй имя `handler`.

Если один обработчик обслуживает все методы контроллера, внедряй его через конструктор. Когда зависимость используется в нескольких методах, по правилам проекта используй обычный конструктор и поле `private readonly`.

## Возврат результата

Если метод только передаёт данные обработчику и возвращает его результат, возвращай `Task` или `Task<T>` напрямую без `async` и `await`.

```csharp
[HttpPost("search")]
public Task<PagedResponse<TaskSearchDto>> Search(
    [FromServices] IGetItemsHandler handler,
    [FromBody] TaskSearchRequest request,
    CancellationToken ct)
{
    return handler.Handle(request, ct);
}
```

Используй `async` и `await`, когда в контроллере нужна дополнительная обработка результата, например формирование ответа `File(...)` по данным и имени файла.

Примеры прямого возврата и выдачи файла смотри в методах `Search` и `ExportLog` в `Neolant.DDRC.Client.Api/Controllers/TasksController.cs`.
