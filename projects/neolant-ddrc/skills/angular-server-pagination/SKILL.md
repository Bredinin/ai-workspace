---
name: angular-server-pagination
description: Применяй при добавлении, изменении и проверке серверной пагинации таблиц AG Grid в Angular-разделах Neolant.DDRC.Client.UI.
---

# Серверная пагинация в Neolant.DDRC

Для переключения страниц и выбора размера страницы используй общий `GridPaginatorComponent` на базе Angular Material. В компоненте раздела запрашивай у сервера страницу с учётом текущих фильтров и сортировки.

Настрой таблицу через `serverGridOptions`. Для обмена данными используй общие типы `GridPage`, `PagedRequest`, `PagedResponse`. Передавай в `rowData` только строки полученной страницы, а в пагинатор — `page`, `pageSize` и `totalCount`. Оставляй встроенную пагинацию AG Grid отключённой.

## Образец и общие компоненты от корня Neolant.DDRC

- Образец реализации в разделе задач — `Neolant.DDRC.Client.UI/src/app/modules/main/task/task.component.ts`.
- Пагинатор — `Neolant.DDRC.Client.UI/src/app/shared/grid/grid-paginator.component.ts`.
- Настройки и типы таблицы — `Neolant.DDRC.Client.UI/src/app/shared/grid/server-grid.ts`.
