---
name: postgres-sql-migrations
description: Применять при создании и редактировании миграций PostgreSQL на FluentMigrator в проектах пользователя.
---

# Миграции PostgreSQL

Изменения схемы и данных в миграциях FluentMigrator записывай на нативном SQL PostgreSQL через `Execute.Sql(...)`.

```csharp
Execute.Sql("ALTER TABLE public.users ADD COLUMN deactivation_date date NULL;");
```
