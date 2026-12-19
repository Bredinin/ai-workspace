- Отвечай по-русски.
- Соблюдай существующий стиль C# и WPF.
- Не добавляй тесты без явной просьбы.
- При изменении контрактов проверяй все связанные мапперы.
- После изменений собирай затронутые проекты.

## Стиль форматирования C#

- Разделяй самостоятельные смысловые блоки одной пустой строкой: проверки с ранним выходом, подготовку данных, условные блоки отрисовки и циклы. Не ставь несколько независимых `if` вплотную друг к другу.
- После проверки с `return` оставляй пустую строку перед следующим смысловым блоком. Связанные объявления переменных и последовательные операции внутри одного блока можно оставлять без пустых строк между ними.
- Для многострочных блоков ставь открывающую и закрывающую фигурные скобки на отдельных строках (Allman), используй отступ в четыре пробела. Короткие инициализаторы объектов можно оставлять в одной строке.
- Однооператорные `if`, особенно проверки с ранним `return`, можно оставлять без фигурных скобок; оператор размещай на следующей строке с отступом.
- Если вызов метода или конструктора не помещается в одну строку, размещай каждый аргумент на отдельной строке с отступом в четыре пробела. Не группируй несколько аргументов на одной строке. Имя метода или конструктора и открывающую `(` оставляй на первой строке, закрывающее `);` размещай на отдельной строке на уровне начала вызова.
- При переносе сложного вызова с вложенными конструкторами предпочитай перенос на уровне внешнего вызова: имя метода и `(` на первой строке, аргумент на следующей с отступом, закрывающее `);` на отдельной строке на уровне имени метода. Если вложенное выражение помещается в строку, сохраняй его целиком.
- Если из вызова метода или конструктора неясно назначение передаваемого аргумента, используй именованный аргумент. Например: `Create(name, body, isCompressed: false, ctn);` вместо `Create(name, body, false, ctn);`.
- Применяй эти правила к новому и изменяемому коду, сохраняя компактность связанных операций внутри смыслового блока.

Пример:

```csharp
var origin = route.Location.GetPoint(_map);
var vertices = route.Bounds.Select(location => location.GetPoint(_map) - (Vector)origin).ToArray();
if (vertices.Any(point => !double.IsFinite(point.X) || !double.IsFinite(point.Y)))
    return;

if (route.IsPedestrian && vertices.Length > 1)
{
    var metersPerMapUnit = _map.DistanceUnit == DistanceUnit.Mile ? 1609.344 : 1000d;
    var dipsPerMeter = _map.GetPixelSize(route.Bounds[0], 1d / metersPerMapUnit, 0).Width;
    dc.PushClip(
        new RectangleGeometry(new Rect(-origin.X, -origin.Y, _map.ActualWidth, _map.ActualHeight))
    );

    dc.DrawGeometry(route.ItemColor, null, PedestrianRouteGeometry.Create(vertices, dipsPerMeter));
    dc.Pop();
}

if (!route.IsSelected)
    return;

if (!route.IsPedestrian && vertices.Length > 1)
    MapSelectionAppearance.DrawOutline(dc, MapSelectionAppearance.CreateContour(vertices, false));

if (!ReferenceEquals(route, ActiveItem))
    return;
```

Пример переноса аргументов конструктора:

```csharp
private static DesignerActivationZoneDto Map(this ActivationZone zone)
{
    return new DesignerActivationZoneDto(
        zone.Id,
        zone.Name,
        zone.Color,
        zone.Length,
        zone.Width,
        zone.Height,
        zone.ActivationTime,
        zone.DeactivationTime,
        zone.Longitude,
        zone.Latitude,
        zone.EventId,
        zone.DeactivationEventId
    );
}
```
