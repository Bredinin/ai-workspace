---
name: ef-core-configurations
description: Применяй при добавлении, изменении и ревью конфигураций сущностей EF Core в Neolant.DDRC.Client.DataContext и Neolant.DDRC.Server.DataContext. Охватывает сопоставление со схемой PostgreSQL и регистрацию конфигураций в обоих контекстах.
---

# Конфигурации EF Core в Neolant.DDRC

## Сопоставление со схемой

Выбери контекст, которому принадлежит сущность. В его каталоге `Configurations` найди все реализации `IEntityTypeConfiguration<TEntity>` для этого типа. Дополни существующую конфигурацию или создай отдельный `internal` класс с суффиксом `Configuration` и методом `Configure(EntityTypeBuilder<TEntity> builder)`.

Сверяй имена, типы столбцов, допустимость `null`, ключи, индексы и поведение при удалении с миграциями соответствующей БД. Для новых имён таблиц и столбцов используй `snake_case`. При явном именовании первичного ключа используй `HasName("pk_...")`, индекса — `HasDatabaseName("ix_...")`, внешнего ключа — `HasConstraintName("fk_...")`. Сохраняй реальные имена существующих объектов, включая регистр.

## Client

Размещай конфигурации в `Neolant.DDRC.Client.DataContext/Configurations`. Указывай схему `public` в `ToTable` и явно задавай имена столбцов через `HasColumnName`. Зарегистрируй новую конфигурацию явно в `OnModelCreating` файла `Neolant.DDRC.Client.DataContext/PostgresClientContext.cs`. Например, для истории состояний используется `modelBuilder.ApplyConfiguration(new TaskStateHistoryConfiguration());`.

Пример сопоставления истории состояний.

```csharp
internal class TaskStateHistoryConfiguration : IEntityTypeConfiguration<TaskStateHistory>
{
    public void Configure(EntityTypeBuilder<TaskStateHistory> builder)
    {
        builder.ToTable("task_state_history", "public");
        builder.HasKey(e => e.Id).HasName("pk_task_state_history");

        builder.Property(e => e.Id).HasColumnName("id");
        builder.Property(e => e.TaskId).HasColumnName("task_id");
        builder.Property(e => e.State).HasColumnName("state");
        builder.Property(e => e.CreatedAt).HasColumnName("created_at");

        builder
            .HasIndex(e => e.TaskId)
            .HasDatabaseName("ix_task_state_history_task_id");

        builder
            .HasOne(e => e.Task)
            .WithMany(e => e.StateHistory)
            .HasForeignKey(e => e.TaskId)
            .HasConstraintName("fk_task_state_history_tasks_task_id")
            .OnDelete(DeleteBehavior.Cascade);
    }
}
```

## Server

Размещай конфигурации в `Neolant.DDRC.Server.DataContext/Configurations` и объявляй их как `internal sealed class`. В `Neolant.DDRC.Server.DataContext/PostgresServerContext.cs` уже вызывается `ApplyConfigurationsFromAssembly(typeof(PostgresServerContext).Assembly)`. Не дублируй регистрацию через `ApplyConfiguration`.

Для основных таблиц используй `ToTable` без явной схемы. Задавай `HasColumnName`, когда имя столбца отличается от имени свойства. Например, в `Neolant.DDRC.Server.DataContext/Configurations/CalculationTaskConfiguration.cs` свойство `DateReceive` соответствует столбцу `"DateReceive"`, а `ExtObjectId` — `ext_object_id`.

```csharp
internal sealed class CalculationTaskLogConfiguration : IEntityTypeConfiguration<CalculationTaskLog>
{
    public void Configure(EntityTypeBuilder<CalculationTaskLog> builder)
    {
        builder.ToTable("calculation_task_logs");

        builder
            .HasOne(x => x.CalculationTask)
            .WithMany(x => x.Logs)
            .HasForeignKey(x => x.CalculationTaskId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}
```

## Проверка

Для изменения схемы применяй `$postgres-sql-migrations`. Сверь итоговую модель с БД с помощью интеграционных тестов соответствующего проекта.

- Client — `tests/Neolant.DDRC.Client.DataAccess.IntegrationTests/Tests/DatabaseSchemaTests.cs`.
- Server — `tests/Neolant.DDRC.Server.Gate.Api.IntegrationTests/Tests/DatabaseSchemaTests.cs`.
