---
name: csharp-contracts
description: Применяй при создании, изменении и ревью контрактов данных в C#, включая DTO, модели запросов и ответов.
---

# Контракты данных в C#

Для простых контрактов данных предпочитай позиционный `record` с первичным конструктором вместо класса с набором свойств `{ get; init; }`. Объявляй параметры прямо после имени типа и используй PascalCase для имён свойств. Сгенерированные свойства не дублируй в теле типа.

```csharp
public sealed record MaterialRowDto(
    Guid Id,
    MaterialTaskTypeDto Type,
    DateTime DateEvent,
    string? Name,
    decimal? Density,
    string? AbsorptionCoefficientEnergy,
    string? DoseFactorEnergy,
    string? DoseFactorThickness
);
```

При переводе существующего DTO на `record` сохраняй имена, типы и допустимость `null`. Проверь места создания объекта, маппинг и сериализацию. Если потребителям нужен конструктор без параметров или сравнение по ссылке, сохрани совместимую форму контракта.
