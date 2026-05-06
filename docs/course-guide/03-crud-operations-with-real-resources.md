# 03 - CRUD Operations With Real Resources

## Goal

See how full CRUD flows are implemented in `DevHabit` by following real resources from request to response.

By the end of this module, you should be able to explain how this project handles:

- reading collections and single resources
- creating new resources
- updating existing resources
- partially updating a resource with `PATCH`
- deleting resources safely

## Course Topics Covered

- Getting resources - `GET`
- Creating resources - `POST`
- Updating resources - `PUT`
- Partially updating resources - `PATCH`
- Deleting resources - `DELETE`
- Adding another resource

## Where This Appears In The Repository

This module mainly uses:

- `src/DevHabit.Api/Controllers/HabitsController.cs`
- `src/DevHabit.Api/Controllers/TagsController.cs`
- `src/DevHabit.Api/Controllers/EntriesController.cs`
- `src/DevHabit.Api/Requests/habits.http`
- `src/DevHabit.Api/Requests/tags.http`
- `src/DevHabit.Api/Requests/entry.http`
- `test/DevHabit.FunctionalTests/Tests/HabitEntryFlowTests.cs`
- `test/DevHabit.IntegrationTests/Tests/TagsController/CreateTagsControllerTests.cs`
- `test/DevHabit.IntegrationTests/Tests/HabitsController/PatchHabitsControllerTests.cs`

## A Simple Way To Think About CRUD

CRUD means:

- **Create** a resource
- **Read** a resource
- **Update** a resource
- **Delete** a resource

In `DevHabit`, those ideas are not only theoretical.  
They appear repeatedly across resource types such as:

- habits
- tags
- entries

This is useful because once you understand one resource well, the others feel much more familiar.

## 1. Getting Resources With `GET`

### Read A Collection

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
[HttpGet]
[ProducesResponseType<PaginationResult<HabitDto>>(StatusCodes.Status200OK)]
[ProducesResponseType(StatusCodes.Status400BadRequest)]
public async Task<IActionResult> GetHabits(
    HabitsParameters habitParameters,
    IValidator<HabitsParameters> validator,
    DevHabitMetrics devHabitMetrics,
    CancellationToken cancellationToken)
{
    string userId = HttpContext.GetUserId();

    await validator.ValidateAndThrowAsync(habitParameters, cancellationToken);

    ShapedPaginationResult<HabitDto> paginationResult = await _dbContext.Habits.AsNoTracking()
        .Where(x => x.UserId == userId)
        .Select(HabitQueries.ProjectToDto())
        .ToShapedPaginationResultAsync(...)
        .WithHateoasAsync(...);

    return Ok(paginationResult);
}
```

What this code does:

- reads all habits that belong to the current user
- applies filters, paging, and shaping
- returns `200 OK`

Why it matters:

- collection reads often do more than “select everything”
- real APIs usually add filtering, paging, and sorting even for simple list endpoints

Course concept this teaches:

- `GET` collection endpoints are often the entry point for browsing resources

### Read A Single Resource

Source: `src/DevHabit.Api/Controllers/TagsController.cs`

```csharp
[HttpGet("{id}")]
[ProducesResponseType<TagDto>(StatusCodes.Status200OK)]
[ProducesResponseType(StatusCodes.Status404NotFound)]
public async Task<IActionResult> GetTag(
    string id,
    TagParameters tagParameters,
    CancellationToken cancellationToken)
{
    string userId = HttpContext.GetUserId();

    ShapedResult<TagDto>? result = await _dbContext.Tags.AsNoTracking()
        .Where(x => x.Id == id && x.UserId == userId)
        .Select(TagQueries.ProjectToDto())
        .ToShapedFirstOrDefaultAsync(tagParameters.Fields, cancellationToken)
        .WithHateoasAsync(CreateLinksForTag(id, tagParameters.Fields), tagParameters.Accept, cancellationToken);

    return result is null ? NotFound() : Ok(result.Item);
}
```

What this code does:

- reads one tag by ID
- scopes it to the current user
- returns `404` if the resource is missing
- returns `200` with the tag if found

Why it matters:

- a single-resource endpoint should make the existence check obvious

Course concept this teaches:

- item endpoints usually follow the pattern: lookup -> not found check -> return representation

### Real Request Example

Source: `src/DevHabit.Api/Requests/habits.http`

```http
### Get Habits
GET {{devHabitApiHostAddress}}/api/habits
Authorization: Bearer {{token}}
Accept: application/vnd.dev-habit.hateoas+json
```

Source: `src/DevHabit.Api/Requests/tags.http`

```http
### Get Tag by Id
GET {{devHabitApiHostAddress}}/api/tags/{{tagId}}
Authorization: Bearer {{token}}
Accept: application/vnd.dev-habit.hateoas+json
```

What these requests do:

- show the collection pattern
- show the item pattern
- show that these routes are protected and require a token

## 2. Creating Resources With `POST`

### Create A Habit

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

- validates the incoming request body
- maps it to a `Habit` entity
- saves it
- returns the created resource

Why it matters:

- create flows are often the easiest place to understand DTO -> entity -> database -> DTO

Course concept this teaches:

- `POST` usually creates a new item inside a collection route

### Create A Tag With Conflict Handling

Source: `src/DevHabit.Api/Controllers/TagsController.cs`

```csharp
bool tagExists = await _dbContext.Tags
    .AnyAsync(x =>
        x.Name.ToLower() == createTagDto.Name.ToLower() &&
        x.UserId == userId,
    cancellationToken);

if (tagExists)
{
    return Problem(
        detail: $"The tag '{createTagDto.Name}' already exists",
        statusCode: StatusCodes.Status409Conflict);
}

_dbContext.Tags.Add(tag);
await _dbContext.SaveChangesAsync(cancellationToken);
```

What this code does:

- checks whether the tag would violate a business rule
- returns `409 Conflict` instead of silently duplicating data

Why it matters:

- create flows are often where business rules become visible

Course concept this teaches:

- `POST` is not only “insert row”; it is “create resource while respecting rules”

### Create An Entry That Depends On Another Resource

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
Habit? habit = await _dbContext.Habits
    .FirstOrDefaultAsync(x => x.Id == createEntryDto.HabitId && x.UserId == userId, cancellationToken);

if (habit is null)
{
    return Problem(
        detail: $"Habit with ID '{createEntryDto.HabitId}' does not exist",
        statusCode: StatusCodes.Status400BadRequest);
}

Entry entry = createEntryDto.ToEntity(userId);

_dbContext.Entries.Add(entry);

await _dbContext.SaveChangesAsync(cancellationToken);
```

What this code does:

- confirms the related habit exists first
- only then creates the entry

Why it matters:

- some resources depend on others
- the controller protects the API from orphaned or invalid data

Course concept this teaches:

- create flows often include resource relationship checks, not only body validation

### Real Request Example

Source: `src/DevHabit.Api/Requests/entry.http`

```http
### Create an entry for a habit
POST {{devHabitApiHostAddress}}/api/entries
Authorization: Bearer {{token}}
Accept: application/json
Content-Type: application/json
Idempotency-Key: 7c748a4c-4277-4851-b128-be35a6e631d3

{
  "habitId": "{{habitId}}",
  "value": 1,
  "notes": "This is a note",
  "date": "2025-06-05"
}
```

This request is especially useful because it shows:

- authorization
- request body structure
- resource dependency through `habitId`
- an idempotency header used by this API

## 3. Updating Resources With `PUT`

### Update A Tag

Source: `src/DevHabit.Api/Controllers/TagsController.cs`

```csharp
[HttpPut("{id}")]
[ProducesResponseType(StatusCodes.Status204NoContent)]
[ProducesResponseType(StatusCodes.Status404NotFound)]
[ProducesResponseType(StatusCodes.Status409Conflict)]
public async Task<IActionResult> UpdateTag(
    string id,
    UpdateTagDto updateTagDto,
    IValidator<UpdateTagDto> validator,
    CancellationToken cancellationToken)
{
    string userId = HttpContext.GetUserId();

    await validator.ValidateAndThrowAsync(updateTagDto, cancellationToken);

    Tag? tag = await _dbContext.Tags
        .FirstOrDefaultAsync(x => x.Id == id && x.UserId == userId, cancellationToken);

    if (tag is null)
    {
        return NotFound();
    }

    tag.UpdateFromDto(updateTagDto);

    await _dbContext.SaveChangesAsync(cancellationToken);

    return NoContent();
}
```

What this code does:

- validates the input
- loads the existing tag
- rejects missing resources
- updates the entity
- saves and returns `204`

Why it matters:

- this is the standard update pattern used throughout the project

Course concept this teaches:

- a strong `PUT` flow is usually: validate -> find -> check -> update -> save -> return `204`

### Update An Entry

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
[HttpPut("{id}")]
public async Task<IActionResult> UpdateEntry(
    string id,
    UpdateEntryDto updateEntryDto,
    IValidator<UpdateEntryDto> validator,
    CancellationToken cancellationToken)
{
    string userId = HttpContext.GetUserId();

    await validator.ValidateAndThrowAsync(updateEntryDto, cancellationToken);

    Entry? entry = await _dbContext.Entries
        .FirstOrDefaultAsync(x => x.Id == id && x.UserId == userId, cancellationToken);

    if (entry is null)
    {
        return NotFound();
    }

    entry.UpdateFromDto(updateEntryDto);

    await _dbContext.SaveChangesAsync(cancellationToken);

    return NoContent();
}
```

What this code does:

- shows the same pattern on another resource type

Why it matters:

- repeated patterns across controllers make APIs easier to learn and maintain

## 4. Partially Updating A Resource With `PATCH`

The most complete `PATCH` example in this project is on habits.

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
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
```

What this code does:

- copies the current entity state into a DTO
- applies patch operations
- validates the patched DTO
- copies allowed changes back to the entity

Why it matters:

- this is safer than directly mutating the entity with arbitrary patch operations

Course concept this teaches:

- partial updates still need a disciplined workflow

### Real Request Example

Source: `src/DevHabit.Api/Requests/habits.http`

```http
### Partially Update Habit
PATCH {{devHabitApiHostAddress}}/api/habits/{{habitId}}
Authorization: Bearer {{token}}
Accept: application/json
Content-Type: application/json

[
  {
    "op": "replace",
    "path": "/name",
    "value": "Daily Coding (Update)"
  },
  {
    "op": "remove",
    "path": "/description"
  }
]
```

### Real Test Example

Source: `test/DevHabit.IntegrationTests/Tests/HabitsController/PatchHabitsControllerTests.cs`

```csharp
Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);
...
Assert.Equal(newHabitName, result.Name);
```

What this test does:

- confirms the patch request succeeds
- confirms the data actually changed afterwards

Why it matters:

- tests prove the CRUD flow works from outside the controller, not only by reading the code

## 5. Deleting Resources With `DELETE`

### Delete A Tag

Source: `src/DevHabit.Api/Controllers/TagsController.cs`

```csharp
[HttpDelete("{id}")]
[ProducesResponseType(StatusCodes.Status204NoContent)]
[ProducesResponseType(StatusCodes.Status404NotFound)]
public async Task<IActionResult> DeleteTag(
    string id,
    CancellationToken cancellationToken)
{
    string userId = HttpContext.GetUserId();

    Tag? tag = await _dbContext.Tags
        .FirstOrDefaultAsync(x => x.Id == id && x.UserId == userId, cancellationToken);

    if (tag is null)
    {
        return NotFound();
    }

    _dbContext.Tags.Remove(tag);

    await _dbContext.SaveChangesAsync(cancellationToken);

    return NoContent();
}
```

### Delete A Habit

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
Habit? habit = await _dbContext.Habits
    .FirstOrDefaultAsync(x => x.Id == id && x.UserId == userId, cancellationToken);

if (habit is null)
{
    return NotFound();
}

_dbContext.Habits.Remove(habit);

await _dbContext.SaveChangesAsync(cancellationToken);

return NoContent();
```

What this code does:

- confirms the resource exists
- removes it
- commits the change

Why it matters:

- delete flows are simple, but they still follow the same reliability pattern as other operations

Course concept this teaches:

- even “simple” CRUD should still be explicit, safe, and user-scoped

## Adding Another Resource

A good way to measure the quality of an API design is to ask:

> When we add another resource, do the patterns still feel consistent?

In `DevHabit`, the answer is mostly yes.

Compare these collection routes:

- `/api/habits`
- `/api/tags`
- `/api/entries`

Compare these create routes:

- `POST /api/habits`
- `POST /api/tags`
- `POST /api/entries`

Compare these delete routes:

- `DELETE /api/habits/{id}`
- `DELETE /api/tags/{id}`
- `DELETE /api/entries/{id}`

Why it matters:

- consistency is one of the reasons the codebase is teachable
- once you understand one controller, the others are easier to predict

Course concept this teaches:

- good REST design scales across resources

## End-To-End CRUD Story

One of the best ways to study CRUD is to follow a realistic sequence:

1. register
2. log in
3. create a habit
4. create entries for that habit
5. read the entries back

Source: `test/DevHabit.FunctionalTests/Tests/HabitEntryFlowTests.cs`

```csharp
HttpResponseMessage registerResponse = await client.PostAsJsonAsync(Routes.AuthRoutes.Register, registerUserDto);
HttpResponseMessage loginResponse = await client.PostAsJsonAsync(Routes.AuthRoutes.Login, loginUserDto);
HttpResponseMessage createHabitResponse = await client.PostAsJsonAsync(Routes.HabitRoutes.Create, createHabitDto);
HttpResponseMessage createFirstEntryResponse = await client.PostAsJsonAsync(Routes.EntryRoutes.Create, createFirstEntryDto);
HttpResponseMessage getEntriesResponse = await client.GetAsync(
    new Uri($"{Routes.EntryRoutes.GetAll}?habit_id={createdHabit.Id}", UriKind.Relative));
```

What this flow shows:

- CRUD does not happen in isolation
- resources often lead naturally to other resources
- entries depend on habits
- reads confirm writes

Why it matters:

- complete flows are easier to remember than isolated endpoint definitions

## Common Mistakes

- Treating `GET`, `POST`, `PUT`, `PATCH`, and `DELETE` as interchangeable
- Returning `200 OK` for creates instead of `201 Created`
- Forgetting to return `404` when an item does not exist
- Updating entities without validating the incoming DTO first
- Forgetting parent-resource checks, such as confirming a habit exists before creating an entry
- Thinking CRUD means “simple forever”; real CRUD often includes paging, filters, validation, and authorization

## Exercises

1. Trace the full flow of `CreateHabit` from `CreateHabitDto` to `CreatedAtAction(...)`.
2. Compare `GetTags` and `GetTag`. Write one sentence explaining the difference between collection retrieval and single-resource retrieval.
3. Open `EntriesController.CreateEntry` and list the exact checks that happen before `_dbContext.Entries.Add(entry)`.
4. Open `HabitsController.PatchHabit` and explain why the code patches a DTO first instead of patching the entity directly.
5. Use the request files to perform this manual flow: register -> login -> create habit -> create entry -> get entries.

## Summary

CRUD in `DevHabit` follows a consistent pattern across resources:

- `GET` returns collections or single items
- `POST` creates new resources
- `PUT` updates full resource state
- `PATCH` applies partial changes carefully
- `DELETE` removes resources after existence and ownership checks

The most important lesson is not only that CRUD exists.  
It is that each CRUD action has:

- a clear route
- a clear validation step
- a clear persistence step
- a clear HTTP response

The next modules will build on this by covering validation, Problem Details, exception handling, and more advanced resource behavior.
