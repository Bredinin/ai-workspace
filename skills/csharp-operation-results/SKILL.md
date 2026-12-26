---
name: csharp-operation-results
description: Применяй при проектировании, изменении и ревью операций C# с несколькими ожидаемыми исходами. Описывает иерархию результатов на основе abstract record, вложенные варианты и их обработку через switch и is.
---

# Результаты операций в C#

Если вызывающий код различает несколько ожидаемых исходов операции и у каждого свой набор данных, предпочитай иерархию `record`. Избегай сочетаний флагов и взаимоисключающих свойств, допускающих `null`, в одном объекте.

Для простой проверки достаточно `bool`, для статуса без дополнительных данных — `enum`. Если операция всегда возвращает данные одной формы, используй обычный контракт по правилам `$csharp-contracts`.

## Объявление результата

К имени операции добавь суффикс `Result` и объяви базовый `abstract record`. Варианты размести внутри него. Для конечных вариантов предпочитай `sealed record`. Данные варианта передавай через позиционные параметры в PascalCase. Вариант без данных объявляй без параметров. В базовый тип выноси только данные, общие для всех исходов.

```csharp
internal abstract record ReserveStockResult
{
    private ReserveStockResult() { }

    public sealed record Reserved(Guid ReservationId) : ReserveStockResult;
    public sealed record InsufficientStock(int Available) : ReserveStockResult;
    public sealed record ProductNotFound : ReserveStockResult;
}
```

В сигнатуре метода указывай базовый тип результата. В этом примере синхронный метод возвращает `ReserveStockResult`, асинхронный — `Task<ReserveStockResult>`. В каждой ветке создавай конкретный вариант, например `return new ReserveStockResult.InsufficientStock(available);`.

## Обработка результата

Используй `switch`, когда нужно различить исходы, и `is`, когда действие требуется только для одного варианта. Извлекай данные при сопоставлении с образцом. Не считай все остальные варианты успехом после проверки одной ошибки.

Решение о бизнес-ошибке принимай в обработчике. В примере операция сообщает доступное количество товара, а обработчик превращает нехватку товара в бизнес-ошибку. Вызовы `errors` иллюстрируют создание исключений. В рабочем коде следуй правилам проекта для бизнес-ошибок и неизвестного типа результата.

```csharp
var result = await inventory.ReserveStock(productId, quantity, ct);

return result switch
{
    ReserveStockResult.Reserved(var reservationId) => reservationId,
    ReserveStockResult.InsufficientStock(var available) => throw errors.InsufficientStock(productId, available),
    ReserveStockResult.ProductNotFound => throw errors.ProductNotFound(productId),

    _ => throw errors.UnsupportedResult(result)
};
```

Сохраняй принятую семантику отмены и технических сбоев. Не превращай произвольное исключение в ожидаемый исход.

При добавлении варианта проверь все места создания и разбора результата, включая проверки через `is` и ветки `default` или `_`. Проверь поведение нового варианта и прежних сценариев в тестах.
