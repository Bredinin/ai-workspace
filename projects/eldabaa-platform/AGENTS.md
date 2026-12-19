# ELDabaa-platform

Если общие правила Workspaces ещё не загружены, прочитай `AGENTS.md` из каталога Workspaces, содержащего проект.

- Отвечай по-русски.
- Соблюдай существующий стиль C# и WPF.
- Не добавляй тесты без явной просьбы.
- При изменении контрактов проверяй все связанные мапперы.
- После изменений собирай затронутые проекты.

## Форматирование C#

- Разделяй самостоятельные проверки, подготовку данных, условные блоки отрисовки и циклы одной пустой строкой. Связанные объявления и операции оставляй вместе.
- Между присваиванием результата вызова и проверкой с ранним `return` оставляй одну пустую строку. Для многострочного вызова она идёт сразу после `);`. После проверки также отделяй следующий смысловой блок пустой строкой.
- Для многострочных блоков ставь открывающую и закрывающую фигурные скобки на отдельных строках (Allman), используй отступ в четыре пробела. Короткие инициализаторы объектов можно оставлять в одной строке.
- Однооператорные `if`, особенно проверки с ранним `return`, можно оставлять без фигурных скобок. Оператор размещай на следующей строке с отступом.
- Для вызовов методов и конструкторов применяй `$csharp-formatting` с лимитом Workspaces. Сначала переноси аргументы внешнего вызова. Если вложенный конструктор помещается на одной строке, сохраняй его целиком.
- Если из вызова метода или конструктора неясно назначение передаваемого аргумента, используй именованный аргумент. Например: `Create(name, body, isCompressed: false, ctn);` вместо `Create(name, body, false, ctn);`.
- Применяй эти правила к новому и изменяемому коду, сохраняя компактность связанных операций внутри смыслового блока.

### Проверки и отрисовка

```csharp
var origin = route.Location.GetPoint(_map);
var vertices = route.Bounds.Select(location => location.GetPoint(_map) - (Vector)origin).ToArray();

if (vertices.Any(point => !double.IsFinite(point.X) || !double.IsFinite(point.Y)))
    return;

if (route.IsPedestrian && vertices.Length > 1)
{
    var metersPerMapUnit = _map.DistanceUnit == DistanceUnit.Mile ? 1609.344 : 1000d;
    var dipsPerMeter = _map.GetPixelSize(route.Bounds[0], 1d / metersPerMapUnit, 0).Width;

    dc.PushClip(new RectangleGeometry(new Rect(-origin.X, -origin.Y, _map.ActualWidth, _map.ActualHeight)));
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

### Перенос аргументов конструктора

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
