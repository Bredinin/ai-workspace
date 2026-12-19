---
name: business-errors
description: Применяй при создании, изменении и ревью бизнес-ошибок Neolant.DDRC с ErrorMetadata и ToException, а также при выборе исключения для неподдерживаемого значения enum или типа экземпляра в switch.
---

# Бизнес-ошибки и исключения Neolant.DDRC

## Коды бизнес-ошибок

Для нарушения бизнес-правила используй перечисление соответствующего раздела с суффиксом `Error`. Для каждого нового значения задай явный числовой код и атрибут `[ErrorMetadata]` с шаблоном сообщения и HTTP-статусом. Сохраняй числовые коды существующих ошибок.

Для локализуемой ошибки укажи `LocalizationKey`. Имена подстановок в шаблоне и переводах должны совпадать.

```csharp
public enum ReceiveError
{
    [ErrorMetadata("Task '{id}' was not found", 400, LocalizationKey = "tasks.errors.notFound")]
    TaskNotFound = 11001,

    [ErrorMetadata("Task '{id}' has no logs", 400, LocalizationKey = "tasks.errors.missingTaskLogs")]
    MissingTaskLogs = 11002
}
```

В обработчике формируй исключение через `ToException(...)`. Для локализуемой ошибки передай `IAppLocalizer`. Если нужны подстановки, передай словарь со значениями по именам без фигурных скобок.

```csharp
if (task == null)
{
    var parameters = new Dictionary<string, string> { { "id", id.ToString() } };
    throw ReceiveError.TaskNotFound.ToException(appLocalizer, parameters);
}
```

Примеры находятся в `Neolant.DDRC.Client.Application.Http/Receive/ReceiveError.cs` и `Neolant.DDRC.Client.Application.Http/Receive/GetItemHandler.cs`.

## Неподдерживаемые значения в switch

Если для неизвестного значения перечисления требуется исключение, используй `UnsupportedEnumValueException` и передай само значение. При сопоставлении по типу используй `UnsupportedInstanceTypeException` и передай сам экземпляр. Оба исключения находятся в `Neolant.DDRC.Platform.Common.Exceptions`.

Сохраняй предусмотренную логикой ветку с результатом по умолчанию, если неизвестное значение допустимо.
