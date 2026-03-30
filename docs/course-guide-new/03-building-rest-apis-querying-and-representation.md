# 03 - Building REST APIs: Querying and Representation

## Learning Goals

By the end of this chapter, you should know how DevHabit supports:
- Searching and filtering
- Sorting
- Pagination (offset and cursor)
- Data shaping (`fields=...`)
- Representation changes driven by headers and query options

## Querying in Controllers

### Snippet 1: Rich Query Pipeline for Entries

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
ShapedPaginationResult<EntryDto> paginationResult = await _dbContext.Entries.AsNoTracking()
    .Where(x => x.UserId == userId)                     // Ownership boundary
    .Where(x => habitId == null || x.HabitId == habitId)
    .Where(x => fromDate == null || x.Date >= fromDate)
    .Where(x => toDate == null || x.Date <= toDate)
    .Where(x => source == null || x.Source == source)
    .Where(x => isArchived == null || x.IsArchived == isArchived)
    .SortByQueryString(sort, EntryMappings.SortMapping.Mappings)
    .Select(EntryQueries.ProjectToDto())                // Projection to API contract
    .ToShapedPaginationResultAsync(page, pageSize, fields, cancellationToken)
    .WithHateoasAsync(new() { ... }, cancellationToken);
```

What this gives you:
- Safe and composable filtering.
- Sorted and paged results.
- Optional shape reduction.

## Sorting Implementation

### Snippet 2: Query String Sorting with Validation

Source: `src/DevHabit.Api/Extensions/QueryableExtensions.cs`

```csharp
public static IQueryable<T> SortByQueryString<T>(
    this IQueryable<T> query,
    string? sortExpression,
    ICollection<SortMapping> mappings,
    string? defaultOrderField = null)
{
    if (string.IsNullOrWhiteSpace(sortExpression))
    {
        return ApplyDefaultOrder(query, defaultOrderField);
    }

    string[] sortFields = sortExpression
        .Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
        .Select(x => x.ToLowerInvariant())
        .ToArray();

    if (!SortMapping.AreAllSortFieldsValid(mappings, sortFields))
    {
        throw new ValidationException([new("sort", $"Sort value '{sortExpression}' is not valid")]);
    }

    return query.OrderBy(orderQuery); // Dynamic LINQ ordering expression
}
```

## Offset Pagination

### Snippet 3: Generic Offset Pagination Helper

Source: `src/DevHabit.Api/Extensions/QueryableExtensions.cs`

```csharp
public static async Task<PaginationResult<T>> ToPaginationResultAsync<T>(
    this IQueryable<T> query,
    int page,
    int pageSize,
    CancellationToken cancellationToken = default)
{
    long totalCount = await query.LongCountAsync(cancellationToken);

    List<T> items = await query
        .Skip((page - 1) * pageSize)
        .Take(pageSize)
        .ToListAsync(cancellationToken);

    return new()
    {
        Data = items,
        Page = page,
        PageSize = pageSize,
        TotalCount = totalCount,
    };
}
```

## Cursor Pagination

### Snippet 4: Cursor Endpoint

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
[HttpGet("cursor")]
public async Task<IActionResult> GetEntriesCursor(EntriesCursorParameters entriesParameters, ...)
{
    if (!string.IsNullOrWhiteSpace(encodedCursor))
    {
        EntryCursorDto? cursor = EntryCursorDto.Decode(encodedCursor);

        if (cursor is not null)
        {
            entriesQuery = entriesQuery.Where(x =>
                x.Date < cursor.Date ||
                x.Date == cursor.Date && string.Compare(x.Id, cursor.Id) <= 0);
        }
    }

    CollectionResult<EntryDto> paginationResult = await entriesQuery
        .OrderByDescending(x => x.Date)
        .ThenByDescending(x => x.Id)
        .Select(EntryQueries.ProjectToDto())
        .ToCursorPaginationResultAsync(limit, cancellationToken);
}
```

### Snippet 5: Cursor Encoding/Decoding

Source: `src/DevHabit.Api/Dtos/Entries/EntryCursorDto.cs`

```csharp
public sealed record EntryCursorDto(string Id, DateOnly Date)
{
    public static string Encode(string id, DateOnly date)
    {
        EntryCursorDto cursor = new(id, date);
        string json = JsonConvert.SerializeObject(cursor);
        return Base64UrlEncoder.Encode(Encoding.UTF8.GetBytes(json));
    }

    public static EntryCursorDto? Decode(string? cursor)
    {
        if (string.IsNullOrWhiteSpace(cursor))
        {
            return null;
        }

        try
        {
            string json = Base64UrlEncoder.Decode(cursor);
            return JsonConvert.DeserializeObject<EntryCursorDto>(json);
        }
        catch
        {
            return null;
        }
    }
}
```

## Data Shaping (`fields`)

### Snippet 6: DataShaper Core

Source: `src/DevHabit.Api/Common/DataShaping/DataShaper.cs`

```csharp
public static ExpandoObject ShapeData<T>(T entity, string? fields = null, ICollection<LinkDto>? links = null)
{
    if (!AreAllFieldsValid<T>(fields))
    {
        throw new ValidationException([new("fields", $"Fields value '{fields}' is not valid")]);
    }

    // Build output object with only requested properties.
    IDictionary<string, object?> shapedObject = new ExpandoObject();
    ...

    return (ExpandoObject)shapedObject;
}
```

## Query Parameters DTO Pattern

Source: `src/DevHabit.Api/Dtos/Habits/HabitsParameters.cs`

```csharp
public sealed record HabitsParameters : AcceptHeaderDto
{
    [FromQuery(Name = "q")]
    public string? SearchTerm { get; init; }

    public HabitType? Type { get; init; }
    public HabitStatus? Status { get; init; }
    public string? Sort { get; init; }
    public string? Fields { get; init; }
    public int Page { get; init; } = 1;

    [FromQuery(Name = "page_size")]
    public int PageSize { get; init; } = 10;
}
```

## Simple Analogy

Imagine an online store search:
- Filtering: choose category and price range.
- Sorting: price low-to-high.
- Pagination: next page.
- Data shaping: ask only for name and price to load faster.

That is exactly what this API does for habits, tags, and entries.

## Common Pitfalls

- Allowing unvalidated `sort` and `fields` values.
- Forgetting deterministic ordering in cursor pagination.
- Running expensive queries without `AsNoTracking()` for read-only endpoints.
- Returning too much data when clients only need a subset.

## Practical Exercises

1. Call `GET /api/habits?q=read&sort=name&fields=id,name&page=1&page_size=2` and inspect result shape.
2. Call `GET /api/entries/cursor?limit=5`, then call next page with returned cursor.
3. Intentionally send invalid `sort` and invalid `fields` to observe validation behavior.

## Next Chapter

Continue with [04 - Validation, Problem Details, and Exception Handling](./04-validation-problem-details-and-exception-handling.md).
