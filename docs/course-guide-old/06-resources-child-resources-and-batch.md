# 06 - Resources, Child Resources, and Batch

## Goal

Learn how this API models multiple resources, manages resource relationships, and supports batch creation for better client efficiency.

## Concepts Covered

- Adding another resource
- Working with child resources
- Batch resource creation
- Practical multi-resource API design

## Code Walkthrough

### 1) Multiple top-level resources

Source: `src/DevHabit.Api/Controllers` (routes)

```csharp
[Route("api/habits")]
public sealed class HabitsController : ControllerBase { ... }

[Route("api/tags")]
public sealed class TagsController : ControllerBase { ... }

[Route("api/entries")]
public sealed class EntriesController : ControllerBase { ... }

[Route("api/users")]
public sealed class UsersController : ControllerBase { ... }
```

Key point:

- The API is organized around clear domain resources, not generic "do-all" endpoints.

### 2) Child resource endpoint: habit-tag relationship

Source: `src/DevHabit.Api/Controllers/HabitTagsController.cs`

```csharp
[ApiController]
[Route("/api/habits/{habitId}/tags")] // Child resource under a parent habit
public sealed class HabitTagsController(ApplicationDbContext dbContext) : ControllerBase
{
    [HttpPut]
    public async Task<IActionResult> UpsertHabitTags(string habitId, UpsertHabitTagsDto upsertHabitTagsDto, ...)
    {
        ...
        habit.HabitTags.RemoveAll(x => !upsertHabitTagsDto.TagIds.Contains(x.TagId));

        string[] tagIdsToAdd = upsertHabitTagsDto.TagIds.Except(currentTagIds).ToArray();
        habit.HabitTags.AddRange(tagIdsToAdd.Select(tagId => new HabitTag { HabitId = habitId, TagId = tagId, ... }));
        ...
    }
}
```

Key point:

- Child resource design expresses ownership context naturally (`habitId` in route).

### 3) Batch creation endpoint

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
[HttpPost("batch")] // POST /api/entries/batch
public async Task<IActionResult> CreateEntryBatch(CreateEntryBatchDto createEntryBatchDto, ...)
{
    ...
    HashSet<string> habitIds = createEntryBatchDto.Entries.Select(x => x.HabitId).ToHashSet();
    List<Habit> existingHabits = await _dbContext.Habits
        .AsNoTracking()
        .Where(x => habitIds.Contains(x.Id) && x.UserId == userId)
        .ToListAsync(cancellationToken);

    if (existingHabits.Count != habitIds.Count)
    {
        return Problem(detail: "One or more habit IDs are invalid", statusCode: StatusCodes.Status400BadRequest);
    }

    List<Entry> entries = createEntryBatchDto.Entries.Select(x => x.ToEntity(userId)).ToList();
    _dbContext.Entries.AddRange(entries);
    await _dbContext.SaveChangesAsync(cancellationToken);
    ...
}
```

Key point:

- Batch endpoints reduce round-trips and improve client performance for bulk operations.

### 4) Related integration resource

Source: `src/DevHabit.Api/Controllers/GitHubController.cs`

```csharp
[Route("api/github")]
public sealed class GitHubController(...) : ControllerBase
{
    [HttpPut("personal-access-token")]
    public async Task<IActionResult> StoreAccessToken(StoreGithubAccessTokenDto storeGithubAccessTokenDto, ...)
    {
        await _gitHubAccessTokenService.StoreAsync(userId, storeGithubAccessTokenDto, cancellationToken);
        return NoContent();
    }
}
```

Key point:

- External integration can be represented as a resource surface (`/api/github/...`) tied to user context.

## Design Tips for Multi-Resource APIs

- Keep each controller focused on one resource boundary.
- Use parent-child routes when relationship context is essential.
- Validate ownership and references before write operations.
- Use batch endpoints only for real client efficiency gains.

## Simple Analogy

Think of habits and tags like playlists and songs:

- Playlist (`habit`) is parent.
- Playlist-song mapping (`habit-tags`) is child/relationship resource.
- Batch create is adding many songs in one request instead of clicking one by one.

## Common Pitfalls

- Creating nested routes everywhere (too deep URLs).
- Not validating all IDs in a batch request.
- Exposing parent IDs in body only and not in route for child resources.
- Returning success when only part of a batch operation succeeded without clear policy.

## Quick Exercise

1. Create two tags and one habit.
2. Call `PUT /api/habits/{habitId}/tags` with both tag IDs.
3. Use `POST /api/entries/batch` to add three entries in one call.
4. Verify the parent-child and batch results through `GET` endpoints.

