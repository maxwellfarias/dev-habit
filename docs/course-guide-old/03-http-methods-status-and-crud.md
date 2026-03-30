# 03 - HTTP Methods, Status Codes, and CRUD

## Goal

Learn how this API implements CRUD using correct HTTP verbs, response codes, and endpoint design practices.

## Concepts Covered

- HTTP methods (`GET`, `POST`, `PUT`, `PATCH`, `DELETE`)
- HTTP status codes used in real controllers
- REST design best practices
- CRUD implementation patterns

## Code Walkthrough

### 1) GET: collection and single resource

Source: `src/DevHabit.Api/Controllers/TagsController.cs`

```csharp
[HttpGet] // GET /api/tags
[ProducesResponseType<PaginationResult<TagDto>>(StatusCodes.Status200OK)]
[ProducesResponseType(StatusCodes.Status400BadRequest)]
public async Task<IActionResult> GetTags(...) { ... }

[HttpGet("{id}")] // GET /api/tags/{id}
[ProducesResponseType<TagDto>(StatusCodes.Status200OK)]
[ProducesResponseType(StatusCodes.Status404NotFound)]
public async Task<IActionResult> GetTag(string id, ...) { ... }
```

Why it is good REST:

- Collection and item routes are separated.
- Response contract and expected status codes are explicit.

### 2) POST: resource creation

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
[HttpPost]
[ProducesResponseType<HabitDto>(StatusCodes.Status201Created)]
[ProducesResponseType(StatusCodes.Status400BadRequest)]
public async Task<ActionResult<HabitDto>> CreateHabit(...)
{
    ...
    return CreatedAtAction(nameof(GetHabit), new { id = habitDto.Id }, habitDto);
}
```

Important detail:

- `201 Created` + `Location` behavior via `CreatedAtAction` is REST-friendly creation semantics.

### 3) PUT and PATCH: full vs partial update

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
[HttpPut("{id}")]
public async Task<IActionResult> UpdateHabit(string id, UpdateHabitDto updateHabitDto, ...)
{
    ...
    if (habit is null) return NotFound();
    habit.UpdateFromDto(updateHabitDto);
    await _dbContext.SaveChangesAsync(cancellationToken);
    return NoContent(); // 204 when update succeeds
}

[HttpPatch("{id}")]
public async Task<IActionResult> PatchHabit(string id, JsonPatchDocument<HabitDto> patchDocument, ...)
{
    ...
    patchDocument.ApplyTo(habitDto, ModelState);
    ...
    return NoContent();
}
```

Key distinction:

- `PUT`: replace/update full logical document shape.
- `PATCH`: send only changes (here using JSON Patch operations).

### 4) DELETE: removal

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
[HttpDelete("{id}")]
[ProducesResponseType(StatusCodes.Status204NoContent)]
[ProducesResponseType(StatusCodes.Status404NotFound)]
public async Task<IActionResult> DeleteEntry(string id, CancellationToken cancellationToken)
{
    ...
    if (entry is null) return NotFound();
    _dbContext.Entries.Remove(entry);
    await _dbContext.SaveChangesAsync(cancellationToken);
    return NoContent();
}
```

## Status Codes You See Frequently in DevHabit

- `200 OK`: successful read or login/refresh
- `201 Created`: successful creation
- `204 No Content`: successful update/delete/archive operations
- `400 Bad Request`: validation or malformed request input
- `401 Unauthorized`: missing/invalid authentication
- `403 Forbidden`: authenticated but not allowed
- `404 Not Found`: resource not found (or ownership-hidden not found)
- `409 Conflict`: uniqueness conflicts (for example duplicate tag name)
- `412 Precondition Failed`: ETag concurrency mismatch
- `429 Too Many Requests`: rate limit reached

## REST Design Best Practices Seen Here

- Use plural nouns for collections (`/api/habits`, `/api/entries`).
- Use route parameters for identity (`/api/habits/{id}`).
- Use query string for filtering/sorting/paging.
- Return consistent error format with Problem Details.
- Prefer idempotent semantics where appropriate.

## Simple Analogy

Imagine an online store:

- `GET` asks "show me products"
- `POST` says "create this order"
- `PUT` says "replace my shipping info"
- `PATCH` says "only change my phone number"
- `DELETE` says "remove this item"

Status codes are the store's official receipt message.

## Common Pitfalls

- Returning `200` for create/update/delete everywhere.
- Using `POST` for updates (harder to reason about idempotency).
- Forgetting `404` checks before updates/deletes.
- Treating `PATCH` like free-form mutation without validation.

## Quick Exercise

1. Compare `CreateHabit`, `UpdateHabit`, `PatchHabit`, and `DeleteHabit`.
2. Note each returned status code and explain why it fits the operation.
3. Add your own table for `EntriesController` with method + route + status outcomes.

