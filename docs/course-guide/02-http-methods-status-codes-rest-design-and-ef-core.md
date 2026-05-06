# 02 - HTTP Methods, Status Codes, REST Design, and EF Core

## Goal

Understand how `DevHabit` turns REST ideas into real ASP.NET Core code by using:

- the correct HTTP methods
- meaningful HTTP status codes
- resource-oriented route design
- Entity Framework Core for persistence

By the end of this module, you should be able to read a controller action and explain:

- what HTTP operation it represents
- which status codes it can return
- how it talks to the database
- why the route design is REST-friendly

## Course Topics Covered

- HTTP methods
- HTTP status codes
- Designing REST APIs - best practices
- Introducing the database and EF Core

## Where This Appears In The Repository

The most useful files for this chapter are:

- `src/DevHabit.Api/Controllers/HabitsController.cs`
- `src/DevHabit.Api/Controllers/TagsController.cs`
- `src/DevHabit.Api/Controllers/EntriesController.cs`
- `src/DevHabit.Api/DependencyInjection.cs`
- `src/DevHabit.Api/Database/ApplicationDbContext.cs`
- `src/DevHabit.Api/Database/ApplicationIdentityDbContext.cs`
- `src/DevHabit.Api/Database/Configurations/HabitConfiguration.cs`
- `src/DevHabit.Api/Database/Configurations/TagConfiguration.cs`
- `src/DevHabit.Api/Extensions/DatabaseExtensions.cs`
- `test/DevHabit.IntegrationTests/Tests/TagsController/CreateTagsControllerTests.cs`
- `test/DevHabit.IntegrationTests/Tests/HabitsController/PatchHabitsControllerTests.cs`

## HTTP Methods In Real Controllers

HTTP methods are the most visible part of a REST API.  
They tell the server what kind of operation the client wants to perform.

### `GET`: Read Data

Source: `src/DevHabit.Api/Controllers/TagsController.cs`

```csharp
[HttpGet]
[ProducesResponseType<PaginationResult<TagDto>>(StatusCodes.Status200OK)]
[ProducesResponseType(StatusCodes.Status400BadRequest)]
public async Task<IActionResult> GetTags(
    TagsParameters tagsParameters,
    IValidator<TagsParameters> validator,
    CancellationToken cancellationToken)
{
    string userId = HttpContext.GetUserId();

    await validator.ValidateAndThrowAsync(tagsParameters, cancellationToken);

    ShapedPaginationResult<TagDto> result = await _dbContext.Tags.AsNoTracking()
        .Where(x => x.UserId == userId)
        .Select(TagQueries.ProjectToDto())
        .ToShapedPaginationResultAsync(...)
        .WithHateoasAsync(...);

    return Ok(result);
}
```

What this code does:

- receives a read-only request
- validates query parameters
- queries the database
- returns a `200 OK` response with data

Why it matters:

- `GET` should not create or modify resources
- this controller uses `AsNoTracking()` because the query is read-only

Course concept this teaches:

- `GET` is for retrieval, and EF Core queries can be optimized differently when no update is needed

### `POST`: Create Data

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
[HttpPost]
[ProducesResponseType<HabitDto>(StatusCodes.Status201Created)]
[ProducesResponseType(StatusCodes.Status400BadRequest)]
public async Task<ActionResult<HabitDto>> CreateHabit(
    CreateHabitDto createHabitDto,
    AcceptHeaderDto acceptHeaderDto,
    IValidator<CreateHabitDto> validator,
    CancellationToken cancellationToken)
{
    string userId = HttpContext.GetUserId();

    await validator.ValidateAndThrowAsync(createHabitDto, cancellationToken);

    Habit habit = createHabitDto.ToEntity(userId);

    _dbContext.Habits.Add(habit);

    await _dbContext.SaveChangesAsync(cancellationToken);

    HabitDto habitDto = habit.ToDto();

    return CreatedAtAction(nameof(GetHabit), new { id = habitDto.Id }, habitDto);
}
```

What this code does:

- validates the incoming body
- maps the DTO into an entity
- adds it to EF Core
- saves it to the database
- returns `201 Created`

Why it matters:

- `POST` usually means “create a new resource under this collection”
- `CreatedAtAction(...)` gives the client a location for the new resource

Course concept this teaches:

- `POST` is the standard method for creating collection items

### `PUT`: Replace or Update A Resource

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
[HttpPut("{id}")]
[ProducesResponseType(StatusCodes.Status204NoContent)]
[ProducesResponseType(StatusCodes.Status404NotFound)]
public async Task<IActionResult> UpdateHabit(
    string id,
    UpdateHabitDto updateHabitDto,
    IValidator<UpdateHabitDto> validator,
    CancellationToken cancellationToken)
{
    string userId = HttpContext.GetUserId();

    await validator.ValidateAndThrowAsync(updateHabitDto, cancellationToken);

    Habit? habit = await _dbContext.Habits
        .FirstOrDefaultAsync(x => x.Id == id && x.UserId == userId, cancellationToken);

    if (habit is null)
    {
        return NotFound();
    }

    habit.UpdateFromDto(updateHabitDto);

    await _dbContext.SaveChangesAsync(cancellationToken);

    return NoContent();
}
```

What this code does:

- looks up the existing resource
- returns `404 Not Found` if it does not exist
- updates the entity
- persists the change
- returns `204 No Content`

Why it matters:

- `PUT` is used when the client sends the new state of the resource
- `204` is a good choice when the update succeeds and the server does not need to send the resource back

Course concept this teaches:

- update operations should be explicit and predictable

### `PATCH`: Partially Update A Resource

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
[HttpPatch("{id}")]
[ProducesResponseType(StatusCodes.Status204NoContent)]
[ProducesResponseType(StatusCodes.Status400BadRequest)]
[ProducesResponseType(StatusCodes.Status404NotFound)]
public async Task<IActionResult> PatchHabit(
    string id,
    JsonPatchDocument<HabitDto> patchDocument,
    CancellationToken cancellationToken)
{
    Habit? habit = await _dbContext.Habits
        .FirstOrDefaultAsync(x => x.Id == id && x.UserId == userId, cancellationToken);

    if (habit is null)
    {
        return NotFound();
    }

    HabitDto habitDto = habit.ToDto();
    patchDocument.ApplyTo(habitDto, ModelState);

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

What this code does:

- loads the existing habit
- applies patch operations to a DTO representation
- validates the result
- copies the new values back to the entity

Why it matters:

- `PATCH` is useful when the client wants to send only the changes
- partial updates still need validation

Course concept this teaches:

- `PATCH` is not “skip validation”; it is “update only part of the resource”

### `DELETE`: Remove A Resource

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
[HttpDelete("{id}")]
[ProducesResponseType(StatusCodes.Status204NoContent)]
[ProducesResponseType(StatusCodes.Status404NotFound)]
public async Task<IActionResult> DeleteEntry(string id, CancellationToken cancellationToken)
{
    string userId = HttpContext.GetUserId();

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

What this code does:

- finds the target resource
- removes it from the context
- commits the deletion

Why it matters:

- `DELETE` should clearly communicate resource removal
- `204 No Content` is a clean response when the deletion succeeds

Course concept this teaches:

- a delete operation is usually simple, but it still needs ownership and existence checks

## Status Codes Used In DevHabit

HTTP status codes are the API’s short, official answer to the client.

Here are the most important ones you will meet in this repository:

| Status Code | Meaning in DevHabit | Typical example |
|---|---|---|
| `200 OK` | The request succeeded and returns data | `GET /api/tags`, `GET /api/entries`, login success |
| `201 Created` | A new resource was created | `POST /api/habits`, `POST /api/tags`, `POST /api/entries` |
| `204 No Content` | The operation succeeded and no body is returned | `PUT`, `PATCH`, `DELETE`, archive/unarchive |
| `400 Bad Request` | The request is invalid | validator failures, malformed patch, missing related habit |
| `401 Unauthorized` | Missing or invalid authentication | protected route without valid token |
| `403 Forbidden` | The user is authenticated but lacks permission | admin-only or restricted authorization cases |
| `404 Not Found` | The target resource does not exist | update/delete/get by unknown ID |
| `409 Conflict` | The request breaks a uniqueness rule | duplicate tag name |
| `412 Precondition Failed` | ETag concurrency check failed | update with stale `If-Match` |
| `429 Too Many Requests` | The caller exceeded rate limits | throttled requests in limited endpoints |

### Real Test Example: `201 Created`

Source: `test/DevHabit.IntegrationTests/Tests/TagsController/CreateTagsControllerTests.cs`

```csharp
HttpResponseMessage response = await client.PostAsJsonAsync(EndpointRoute, createDto);

Assert.Equal(HttpStatusCode.Created, response.StatusCode);

Uri? locationHeader = response.Headers.Location;
Assert.NotNull(locationHeader);
```

What this code does:

- sends a create request
- confirms the API returned `201 Created`
- confirms the `Location` header exists

Why it matters:

- this is strong evidence that the controller is using REST-friendly creation behavior

Course concept this teaches:

- good APIs do not only return the right JSON; they also return the right status and headers

### Real Test Example: `400 Bad Request`, `404 Not Found`, `409 Conflict`

Source: `test/DevHabit.IntegrationTests/Tests/TagsController/CreateTagsControllerTests.cs`

```csharp
Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
...
Assert.Equal(HttpStatusCode.Conflict, response.StatusCode);
```

Source: `test/DevHabit.IntegrationTests/Tests/HabitsController/PatchHabitsControllerTests.cs`

```csharp
Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
```

What this code does:

- verifies invalid input returns `400`
- verifies duplicate data returns `409`
- verifies missing resources return `404`

Why it matters:

- different failure cases should not all collapse into the same generic response

Course concept this teaches:

- status codes are part of the API contract, not an afterthought

## REST Design Best Practices You Can See Here

### 1. Collection Routes And Item Routes Are Separate

Examples:

- `/api/habits`
- `/api/habits/{id}`
- `/api/tags`
- `/api/tags/{id}`

Why it matters:

- the route structure clearly distinguishes “many” from “one”

### 2. Use Nouns For Resources

Examples:

- `habits`
- `entries`
- `tags`

Why it matters:

- URLs represent resources, not custom command names

### 3. Use Query String For Retrieval Options

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
ShapedPaginationResult<EntryDto> paginationResult = await _dbContext.Entries.AsNoTracking()
    .Where(x => x.UserId == userId)
    .Where(x => habitId == null || x.HabitId == habitId)
    .Where(x => fromDate == null || x.Date >= fromDate)
    .Where(x => toDate == null || x.Date <= toDate)
    .Where(x => source == null || x.Source == source)
    .Where(x => isArchived == null || x.IsArchived == isArchived)
    .SortByQueryString(sort, EntryMappings.SortMapping.Mappings)
    .Select(EntryQueries.ProjectToDto())
    .ToShapedPaginationResultAsync(page, pageSize, fields, cancellationToken);
```

What this code does:

- uses query parameters for filtering, sorting, paging, and field selection

Why it matters:

- clients can ask for different views of the same resource collection without changing the route itself

Course concept this teaches:

- query string parameters are the normal place for collection retrieval options

### 4. Return Explicit Status Metadata

Source: `src/DevHabit.Api/Controllers/TagsController.cs`

```csharp
[ProducesResponseType<TagDto>(StatusCodes.Status201Created)]
[ProducesResponseType(StatusCodes.Status400BadRequest)]
[ProducesResponseType(StatusCodes.Status409Conflict)]
```

What this code does:

- documents the main outcomes of the endpoint directly on the action

Why it matters:

- it helps both readers and tooling understand the contract

Course concept this teaches:

- good API design includes self-documenting controller metadata

## Introducing EF Core In This Project

Entity Framework Core is the library that lets this project work with PostgreSQL using C# objects instead of writing raw SQL for every operation.

Simple analogy:

- your C# entity classes are one language
- your database tables are another language
- EF Core is the translator between them

## Database Registration

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddDbContext<ApplicationDbContext>(options => options
    .UseNpgsql(builder.Configuration.GetConnectionString("Database"), npgsqlOptions =>
        npgsqlOptions.MigrationsHistoryTable(HistoryRepository.DefaultTableName, Schemas.Application))
    .UseSnakeCaseNamingConvention());

builder.Services.AddDbContext<ApplicationIdentityDbContext>(options => options
    .UseNpgsql(builder.Configuration.GetConnectionString("Database"), npgsqlOptions =>
        npgsqlOptions.MigrationsHistoryTable(HistoryRepository.DefaultTableName, Schemas.Identity))
    .UseSnakeCaseNamingConvention());
```

What this code does:

- registers two EF Core contexts
- connects both to PostgreSQL
- uses snake_case naming conventions
- stores migration history separately for each schema

Why it matters:

- application data and identity/authentication data are intentionally separated

Course concept this teaches:

- real systems often use more than one `DbContext` when responsibilities differ

## The Main Application `DbContext`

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
    }
}
```

What this code does:

- defines which entity sets belong to the application database
- applies configuration classes
- places the tables in the application schema

Why it matters:

- `DbContext` is the main EF Core unit for querying and saving data

Course concept this teaches:

- EF Core persistence starts with entities plus a context that knows how to map them

## The Identity `DbContext`

Source: `src/DevHabit.Api/Database/ApplicationIdentityDbContext.cs`

```csharp
public sealed class ApplicationIdentityDbContext(DbContextOptions<ApplicationIdentityDbContext> options)
    : IdentityDbContext(options)
{
    public DbSet<RefreshToken> RefreshTokens => Set<RefreshToken>();

    protected override void OnModelCreating(ModelBuilder builder)
    {
        base.OnModelCreating(builder);

        builder.HasDefaultSchema(Schemas.Identity);
        builder.Entity<IdentityUser>().ToTable("asp_net_users");
        builder.Entity<IdentityRole>().ToTable("asp_net_roles");
    }
}
```

What this code does:

- extends ASP.NET Core Identity persistence
- stores auth-related tables in a separate schema
- adds refresh tokens to the identity side of the data model

Why it matters:

- security and application data are related, but not the same concern

Course concept this teaches:

- persistence design is part of architecture, not just storage

## Entity Configuration With Fluent API

Source: `src/DevHabit.Api/Database/Configurations/HabitConfiguration.cs`

```csharp
public void Configure(EntityTypeBuilder<Habit> builder)
{
    builder.HasKey(x => x.Id);

    builder.Property(x => x.Id).HasMaxLength(500);
    builder.Property(x => x.UserId).HasMaxLength(500);
    builder.Property(x => x.Name).HasMaxLength(100);
    builder.Property(x => x.Description).HasMaxLength(500);

    builder.OwnsOne(x => x.Frequency);
    builder.OwnsOne(x => x.Target, targetBuilder =>
    {
        targetBuilder.Property(x => x.Unit).HasMaxLength(100);
    });

    builder.OwnsOne(x => x.Milestone);

    builder.HasOne<User>()
        .WithMany()
        .HasForeignKey(x => x.UserId);

    builder.HasMany(x => x.Tags)
        .WithMany()
        .UsingEntity<HabitTag>();
}
```

What this code does:

- defines primary keys
- adds length limits
- maps owned objects such as `Frequency` and `Target`
- maps relationships

Why it matters:

- many important rules live in configuration, not only inside the entity class

Course concept this teaches:

- EF Core Fluent API is how you control the database shape in detail

Source: `src/DevHabit.Api/Database/Configurations/TagConfiguration.cs`

```csharp
builder.HasIndex(x => new { x.UserId, x.Name }).IsUnique();
```

What this code does:

- enforces unique tag names per user at the database level

Why it matters:

- some business rules should be protected in the database, not only in controller logic

Course concept this teaches:

- a robust API usually validates rules in more than one layer

## Migrations And Startup Persistence Workflow

Source: `src/DevHabit.Api/Extensions/DatabaseExtensions.cs`

```csharp
public static async Task ApplyMigrationsAsync(this WebApplication app)
{
    await app.ApplyMigrationsAsync<ApplicationDbContext>();
    await app.ApplyMigrationsAsync<ApplicationIdentityDbContext>();
}
```

Source: `src/DevHabit.Api/Program.cs`

```csharp
if (app.Environment.IsDevelopment())
{
    await app.ApplyMigrationsAsync();
    await app.SeedInitialDataAsync();
}
```

What this code does:

- applies migrations automatically in development
- seeds the initial roles

Why it matters:

- the database can stay synchronized with the code during local development

Course concept this teaches:

- persistence includes schema evolution, not only querying and saving

You can also see the generated migration files in:

- `src/DevHabit.Api/Migrations/Application`
- `src/DevHabit.Api/Migrations/Identity`

## How CRUD And EF Core Connect

When you read a controller, the persistence flow usually looks like this:

1. receive the HTTP request
2. validate the input
3. query the database with EF Core
4. add, update, or remove entities
5. call `SaveChangesAsync()`
6. return the correct HTTP status code

That same pattern appears all over `DevHabit`.

## Common Mistakes

- Using `POST` for every write operation
- Returning `200 OK` for create, update, and delete without thinking
- Forgetting `CreatedAtAction(...)` on create endpoints
- Exposing EF Core entities directly as public API contracts
- Forgetting `AsNoTracking()` on read-only queries
- Treating database configuration as “optional cleanup” instead of part of the design

## Exercises

1. Open `TagsController.GetTags` and list every step between receiving the request and returning `Ok(result)`.
2. Compare `CreateHabit`, `UpdateHabit`, `PatchHabit`, and `DeleteEntry`. Write the HTTP method and expected success status code for each one.
3. Open `ApplicationDbContext` and name every `DbSet` in the main application database.
4. Open `HabitConfiguration` and identify one key rule, one property limit, and one relationship mapping.
5. Open one migration file in `src/DevHabit.Api/Migrations/Application` and connect it to the entity or configuration that likely produced it.

## Summary

This repository uses HTTP methods intentionally:

- `GET` reads data
- `POST` creates resources
- `PUT` updates resource state
- `PATCH` applies partial updates
- `DELETE` removes resources

It also uses status codes intentionally:

- `200`, `201`, and `204` for success
- `400`, `404`, `409`, and others for specific failure cases

Under the surface, EF Core handles the persistence layer through:

- registered `DbContext` types
- entity and configuration classes
- migrations
- `SaveChangesAsync()` as the commit point

The next module will apply these ideas directly to complete CRUD flows for habits, tags, and entries.
