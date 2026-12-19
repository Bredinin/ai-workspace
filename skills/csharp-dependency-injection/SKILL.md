---
name: csharp-dependency-injection
description: Применяй при создании, подключении и ревью обработчиков, сервисов и репозиториев в C# для регистрации зависимостей в IServiceCollection, внедрения через конструктор и именования приватных полей экземпляра.
---

# Регистрация и внедрение зависимостей в C#

## Контракт и реализация

Объявляй публичный интерфейс и следом в том же файле размещай его реализацию в виде `internal sealed class`. В потребителях запрашивай интерфейс через конструктор, если проект не предусматривает другой способ внедрения. Вид конструктора выбирай по правилам проекта.

```csharp
public interface IGetOrderHandler
{
    Task<Order?> Handle(Guid id, CancellationToken ct);
}

internal sealed class GetOrderHandler(IOrderRepository orders) : IGetOrderHandler
{
    public Task<Order?> Handle(Guid id, CancellationToken ct) => orders.GetById(id, ct);
}
```

## Поля и параметры конструктора

Приватные поля экземпляра именуй в стиле `_camelCase`. Используй `readonly`, если поле не требует переприсваивания после создания объекта.

В обычном конструкторе сохраняй внедряемые зависимости в полях `private readonly`. Для параметра используй то же имя без начального подчёркивания.

```csharp
private readonly IOrderRepository _orderRepository;
private readonly IAppLocalizer _appLocalizer;

public GetOrderHandler(
    IOrderRepository orderRepository,
    IAppLocalizer appLocalizer)
{
    _orderRepository = orderRepository;
    _appLocalizer = appLocalizer;
}
```

## Регистрация в проекте

Регистрируй зависимости в проекте, которому принадлежит реализация. Используй публичный статический класс `ServiceCollectionExtensions` и метод расширения `Add...` для `IServiceCollection`. Если для этой группы зависимостей уже есть метод, дополни его. В точке запуска приложения подключай группу одним вызовом.

Для обработчиков явно указывай пару интерфейса и реализации через `AddScoped<TInterface, TImplementation>()`. Для остальных зависимостей учитывай требуемое время жизни. Возвращай `services` с цепочкой регистраций, каждый вызов пиши на отдельной строке. Завершающую `;` ставь на отдельной строке на уровне точек вызовов.

```csharp
public static class ServiceCollectionExtensions
{
    public static IServiceCollection AddHttpHandlers(this IServiceCollection services, IConfiguration configuration)
    {
        return services
            .AddScoped<IGetOrderHandler, GetOrderHandler>()
            .AddScoped<ICancelOrderHandler, CancelOrderHandler>()
            ;
    }
}
```

При добавлении зависимости проверь всю цепочку — от вызова метода расширения до регистрации интерфейсов, которые запрашивает конструктор реализации.
