---
name: angular-server-pagination
description: Применяй при добавлении, изменении и проверке серверной пагинации и сортировки таблиц AG Grid в Neolant.DDRC.Client.UI и соответствующих запросов в Neolant.DDRC.Client.Application.Http.
---

# Серверная пагинация в Neolant.DDRC

Для переключения страниц и выбора размера страницы используй общий `GridPaginatorComponent` на базе Angular Material. В компоненте раздела запрашивай у сервера страницу с учётом текущих фильтров и сортировки.

Настрой таблицу через `serverGridOptions`. Для обмена данными используй общие типы `GridPage`, `PagedRequest`, `PagedResponse`. Передавай в `rowData` только строки полученной страницы, а в пагинатор — `page`, `pageSize` и `totalCount`. Оставляй встроенную пагинацию AG Grid отключённой.

## Серверная сортировка

Сохраняй порядок сортировки AG Grid на сервере. При сортировке по возрастанию помещай `null` перед всеми остальными значениями. Строки сравнивай с учётом регистра.

Особенности поведения фронтенда описывай в этом скилле. Не дублируй их в комментариях к коду.

## Образец и общие компоненты от корня Neolant.DDRC

- Образец реализации в разделе задач — `Neolant.DDRC.Client.UI/src/app/modules/main/task/task.component.ts`.
- Ключи сортировки задач — метод `SortKeys` в `Neolant.DDRC.Client.Application.Http/Receive/TaskPageQueryProvider.cs`.
- Пагинатор — `Neolant.DDRC.Client.UI/src/app/shared/grid/grid-paginator.component.ts`.
- Настройки и типы таблицы — `Neolant.DDRC.Client.UI/src/app/shared/grid/server-grid.ts`.
