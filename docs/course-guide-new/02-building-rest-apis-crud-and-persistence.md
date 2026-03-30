# 02 - Building REST APIs: CRUD and Persistence

## Learning Goals

By the end of this chapter, you should understand:
- How HTTP methods and status codes are used in real controllers
- How EF Core maps C# entities to PostgreSQL tables
- How CRUD flows are implemented from DTO to database
- How child resources and new resources are added

## HTTP Methods and Status Codes in Practice

### Snippet 1: Create (POST) with `201 Created`

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
[HttpPost]
public async Task<ActionResult<HabitDto>> CreateHabit(...)
{
    // Validate incoming DTO before any persistence work.
    await validator.ValidateAndThrowAsync(createHabitDto, cancellationToken);

    Habit habit = createHabitDto.ToEntity(userId);
    _dbContext.Habits.Add(habit);
    await _dbContext.SaveChangesAsync(cancellationToken);

    HabitDto habitDto = habit.ToDto();

    // Return 201 with location to the newly created resource.
    return CreatedAtAction(nameof(GetHabit), new { id = habitDto.Id }, habitDto);
}
```

### Snippet 2: Replace (PUT) with `204 NoContent`

Source: `src/DevHabit.Api/Controllers/TagsController.cs`

```csharp
[HttpPut("{id}")]
public async Task<IActionResult> UpdateTag(string id, UpdateTagDto updateTagDto, ...)
{
    await validator.ValidateAndThrowAsync(updateTagDto, cancellationToken);

    Tag? tag = await _dbContext.Tags
        .FirstOrDefaultAsync(x => x.Id == id && x.UserId == userId, cancellationToken);

    if (tag is null)
    {
        return NotFound(); // 404 for missing resource
    }

    tag.UpdateFromDto(updateTagDto);
    await _dbContext.SaveChangesAsync(cancellationToken);

    return NoContent(); // 204 for successful update with no response body
}
```

### Snippet 3: Partial update (PATCH)

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
[HttpPatch("{id}")]
public async Task<IActionResult> PatchHabit(string id, JsonPatchDocument<HabitDto> patchDocument, ...)
{
    Habit? habit = await _dbContext.Habits
        .FirstOrDefaultAsync(x => x.Id == id && x.UserId == userId, cancellationToken);

    if (habit is null)
    {
        return NotFound();
    }

    HabitDto habitDto = habit.ToDto();
    patchDocument.ApplyTo(habitDto, ModelState); // Apply JSON Patch operations

    if (!TryValidateModel(habitDto))
    {
        throw new ValidationException(...);
    }

    habit.Name = habitDto.Name;
    habit.Description = habitDto.Description;
    habit.UpdatedAtUtc = DateTime.UtcNow;

    await _dbContext.SaveChangesAsync(cancellationToken);
    return NoContent();
}
```

### Snippet 4: Delete (DELETE)

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
[HttpDelete("{id}")]
public async Task<IActionResult> DeleteEntry(string id, CancellationToken cancellationToken)
{
    Entry? entry = await _dbContext.Entries
        .FirstOrDefaultAsync(x => x.Id == id && x.UserId == userId, cancellationToken);

    if (entry is null)
    {
        return NotFound();
    }

    _dbContext.Entries.Remove(entry);
    await _dbContext.SaveChangesAsync(cancellationToken);

    return NoContent();
}
```

## EF Core Persistence Layer

### Snippet 5: Main DbContext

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

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.HasDefaultSchema(Schemas.Application);
        modelBuilder.ApplyConfiguration(new HabitConfiguration());
        modelBuilder.ApplyConfiguration(new EntryConfiguration());
        modelBuilder.ApplyConfiguration(new TagConfiguration());
    }
}
```

### Snippet 6: Relationship Configuration

Source: `src/DevHabit.Api/Database/Configurations/HabitConfiguration.cs`

```csharp
builder.HasMany(x => x.Tags)
    .WithMany()
    .UsingEntity<HabitTag>(); // Many-to-many via join entity
```

Source: `src/DevHabit.Api/Database/Configurations/HabitTagConfiguration.cs`

```csharp
builder.HasKey(x => new { x.HabitId, x.TagId }); // Composite key for join table
```

## Adding Another Resource and Child Resource

Resources included beyond `habits`:
- `tags`
- `entries`
- `users`
- `github`
- `entries/imports`

Child resource example:
- `/api/habits/{habitId}/tags`

### Snippet 7: Child Resource Upsert

Source: `src/DevHabit.Api/Controllers/HabitTagsController.cs`

```csharp
[HttpPut]
public async Task<IActionResult> UpsertHabitTags(string habitId, UpsertHabitTagsDto upsertHabitTagsDto, ...)
{
    Habit? habit = await _dbContext.Habits
        .Include(x => x.HabitTags)
        .FirstOrDefaultAsync(x => x.Id == habitId && x.UserId == userId, cancellationToken);

    if (habit is null)
    {
        return NotFound();
    }

    // Replace relationship set: remove old links, add new links.
    habit.HabitTags.RemoveAll(x => !upsertHabitTagsDto.TagIds.Contains(x.TagId));
    ...
}
```

## Design Notes for Beginners

- Controllers should be thin: validate, orchestrate, return status.
- DTOs are API contracts; entities are persistence models.
- `AsNoTracking()` is used in read-only queries for performance.

## Simple Analogy

Think of EF Core as a translator:
- You speak C# objects.
- PostgreSQL speaks tables and rows.
- EF Core translates both directions and tracks changes.

## Common Pitfalls

- Returning `200 OK` for creation instead of `201 Created`.
- Updating entities without checking user ownership.
- Mixing entity and DTO responsibilities.
- Forgetting to validate before persistence.

## Practical Exercises

1. Trace one full flow for `POST /api/tags` from request DTO to database save.
2. Add a temporary breakpoint in a `PUT` endpoint and inspect entity state before and after `SaveChangesAsync`.
3. Compare behavior of `PATCH` vs `PUT` in habits.

## Next Chapter

Continue with [03 - Building REST APIs: Querying and Representation](./03-building-rest-apis-querying-and-representation.md).
