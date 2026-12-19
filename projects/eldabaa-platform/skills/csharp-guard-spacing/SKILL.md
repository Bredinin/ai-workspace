---
name: csharp-guard-spacing
description: Применяй при написании и правке C# в проекте, когда после вызова метода идёт проверка результата с ранним выходом.
---

# Пустая строка перед проверкой результата

Оставляй одну пустую строку между присваиванием результата вызова и следующим `if` с ранним `return`. При многострочном вызове ставь пустую строку сразу после закрывающего `);`. Связанные строки подготовки данных оставляй вместе.

```csharp
var result = await FileDialogHelper.Open(
    filter: FileDialogFilter.Create("FileDialog.AssessmentImport.Description", ".json")
);

if (CurrentScenario == null || result is not FileDialogHelper.OpenFileResult.Success successResult)
    return;
```
