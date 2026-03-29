# 04 - EF Core and Persistence

## Goal

Understand how DevHabit maps domain data to PostgreSQL using Entity Framework Core, including contexts, entities, relationships, and migrations.

## Concepts Covered

- Introducing the database and EF Core
- Entity modeling
- DbContext responsibilities
- Entity configuration with Fluent API
- Relationship mapping (one-to-many, many-to-many, one-to-one)
- Migrations and startup migration application

## Code Walkthrough

### 1) Main application `DbContext`

Source: `src/DevHabit.Api/Database/ApplicationDbContext.cs`

```csharp
public sealed class ApplicationDbContext(DbContextOptions<ApplicationDbContext> options)
    : DbContext(options)
{
    public DbSet<Habit> Habits => Set<Habit>();
    public DbSet<Entry> Entries => Set<Entry>();
    public DbSet<Tag> Tags => Set<Tag>();
    public DbSet<HabitTag> HabitTags => Set<HabitTag>();
    public DbSet<User> Users => Set<User>();
    public DbSet<GitHubAccessToken> GitHubAccessTokens => Set<GitHubAccessToken>();
    public DbSet<EntryImportJob> EntryImportJobs => Set<EntryImportJob>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.HasDefaultSchema(Schemas.Application);
        modelBuilder.ApplyConfiguration(new HabitConfiguration());
        modelBuilder.ApplyConfiguration(new EntryConfiguration());
        modelBuilder.ApplyConfiguration(new TagConfiguration());
        ...
    }
}
```

Key point:

- The context is the unit that EF Core uses to query and save domain data.

### 2) Separate identity context

Source: `src/DevHabit.Api/Database/ApplicationIdentityDbContext.cs`

```csharp
public sealed class ApplicationIdentityDbContext(DbContextOptions<ApplicationIdentityDbContext> options)
    : IdentityDbContext(options)
{
    public DbSet<RefreshToken> RefreshTokens => Set<RefreshToken>();

    protected override void OnModelCreating(ModelBuilder builder)
    {
        base.OnModelCreating(builder);
        builder.HasDefaultSchema(Schemas.Identity); // Separate schema for auth tables
        builder.Entity<IdentityUser>().ToTable("asp_net_users");
        ...
    }
}
```

Key point:

- App data and identity/auth data are isolated with separate contexts and schemas.

### 3) Entity example

Source: `src/DevHabit.Api/Entities/Habit.cs`

```csharp
public sealed class Habit
{
    public required string Id { get; set; }
    public required string UserId { get; set; }
    public required string Name { get; set; }
    public HabitType Type { get; set; }
    public required Frequency Frequency { get; set; } // Value object style
    public required Target Target { get; set; }       // Owned by Habit
    public Milestone? Milestone { get; set; }         // Optional owned object

    public List<HabitTag> HabitTags { get; } = [];
    public List<Tag> Tags { get; } = [];
}
```

Key point:

- The entity includes scalar properties plus navigation properties for relationships.

### 4) Relationship and constraints mapping

Source: `src/DevHabit.Api/Database/Configurations/TagConfiguration.cs`

```csharp
public sealed class TagConfiguration : IEntityTypeConfiguration<Tag>
{
    public void Configure(EntityTypeBuilder<Tag> builder)
    {
        builder.HasKey(x => x.Id);
        builder.Property(x => x.Name).HasMaxLength(50);
        builder.Property(x => x.Description).HasMaxLength(500);

        // Unique tag name per user
        builder.HasIndex(x => new { x.UserId, x.Name }).IsUnique();

        builder.HasOne<User>()
            .WithMany()
            .HasForeignKey(x => x.UserId);
    }
}
```

Key point:

- Fluent API is used for schema rules that should be enforced at database level.

### 5) Migration application at startup (development)

Source: `src/DevHabit.Api/Extensions/DatabaseExtensions.cs`

```csharp
public static async Task ApplyMigrationsAsync(this WebApplication app)
{
    await app.ApplyMigrationsAsync<ApplicationDbContext>();
    await app.ApplyMigrationsAsync<ApplicationIdentityDbContext>();
}
```

Key point:

- In development, migrations are applied automatically when the app starts.

## Relationship Types in This Project

- `User -> Habits` (one-to-many)
- `User -> Tags` (one-to-many)
- `Habit -> Entries` (one-to-many)
- `Habit <-> Tag` through `HabitTag` (many-to-many)
- `User -> GitHubAccessToken` (one-to-one)
- `IdentityUser -> RefreshTokens` (one-to-many from identity perspective)

## Simple Analogy

Think of EF Core as a translator:

- C# classes are your language.
- SQL tables are database language.
- EF Core translates both directions and keeps them synchronized.

## Common Pitfalls

- Exposing entities directly in API responses (couples API to database shape).
- Forgetting `AsNoTracking()` for read-only queries.
- Missing unique indexes for domain rules.
- Using one giant `DbContext` for unrelated concerns.

## Quick Exercise

1. Follow `CreateTag` flow: DTO -> entity mapping -> `_dbContext.Tags.Add` -> `SaveChangesAsync`.
2. Locate where uniqueness is enforced in code and in database configuration.
3. Open one migration file in `src/DevHabit.Api/Migrations/Application` and connect it to the entity/configuration that produced it.

