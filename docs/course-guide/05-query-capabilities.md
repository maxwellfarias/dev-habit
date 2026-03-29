# 05 - Query Capabilities

## Goal

Learn how the API supports practical read operations: searching, filtering, sorting, pagination (offset and cursor), and data shaping.

## Concepts Covered

- Searching and filtering
- Sorting
- Pagination
- Cursor pagination
- Data shaping (`fields=...`)

## Code Walkthrough

### 1) Filtering in controller query pipeline

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
ShapedPaginationResult<EntryDto> paginationResult = await _dbContext.Entries.AsNoTracking()
    .Where(x => x.UserId == userId)                       // Ownership filter
    .Where(x => habitId == null || x.HabitId == habitId) // Optional habit filter
    .Where(x => fromDate == null || x.Date >= fromDate)  // Optional from date
    .Where(x => toDate == null || x.Date <= toDate)      // Optional to date
    .Where(x => source == null || x.Source == source)    // Optional source enum
    .Where(x => isArchived == null || x.IsArchived == isArchived)
    .SortByQueryString(sort, EntryMappings.SortMapping.Mappings)
    .Select(EntryQueries.ProjectToDto())
    .ToShapedPaginationResultAsync(page, pageSize, fields, cancellationToken);
```

Key point:

- Filters are optional and composed in one query expression.

### 2) Sorting parser with field validation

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

    string[] sortFields = sortExpression.Split(',', ...).Select(x => x.ToLowerInvariant()).ToArray();

    if (!SortMapping.AreAllSortFieldsValid(mappings, sortFields))
    {
        throw new ValidationException([new("sort", $"Sort value '{sortExpression}' is not valid")]);
    }

    ...
    return query.OrderBy(orderQuery); // Dynamic LINQ expression
}
```

Key point:

- Sort fields are validated before dynamic ordering, reducing unsafe query behavior.

### 3) Offset pagination result contract

Source: `src/DevHabit.Api/Common/Pagination/PaginationResult.cs`

```csharp
public sealed record PaginationResult<T> : ICollectionResult<T>, IPaginationResult, ILinksResponse
{
    public required IReadOnlyCollection<T> Data { get; init; }
    public int Page { get; init; }
    public int PageSize { get; init; }
    public long TotalCount { get; init; }
    public long TotalPages => (int)Math.Ceiling(TotalCount / (double)PageSize);
    public bool HasPreviousPage => Page > 1;
    public bool HasNextPage => Page < TotalPages;
    public IReadOnlyCollection<LinkDto> Links { get; init; } = [];
}
```

Key point:

- Pagination metadata is first-class, not implicit.

### 4) Cursor pagination encoding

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
}
```

Key point:

- Cursor carries enough state (`Id`, `Date`) to continue the stream consistently.

### 5) Data shaping with field list

Source: `src/DevHabit.Api/Common/DataShaping/DataShaper.cs`

```csharp
public static ExpandoObject ShapeData<T>(T entity, string? fields = null, ICollection<LinkDto>? links = null)
{
    if (!AreAllFieldsValid<T>(fields))
    {
        throw new ValidationException([new("fields", $"Fields value '{fields}' is not valid")]);
    }

    HashSet<string> fieldsSet = fields?
        .Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
        .ToHashSet(StringComparer.OrdinalIgnoreCase) ?? [];

    ...
}
```

Key point:

- Clients can request only specific fields, but invalid fields are rejected cleanly.

## Query Features in Endpoints

- `HabitsController.GetHabits`: search (`q`), filter by type/status, sort, page, fields
- `TagsController.GetTags`: search (`q`), sort, page, fields
- `EntriesController.GetEntries`: habit/date/source/archive filters, sort, page, fields
- `EntriesController.GetEntriesCursor`: cursor + limit for large sequential reads

## Simple Analogy

Think of querying as shopping filters:

- Search term = keyword search
- Filtering = category/price checkboxes
- Sorting = "lowest to highest"
- Pagination = next page button
- Data shaping = only showing columns you care about

## Common Pitfalls

- Accepting arbitrary sort fields without validation.
- Returning huge payloads without paging defaults.
- Ignoring ownership filter (`userId`) in queries.
- Applying paging before filter/sort logic.

## Quick Exercise

1. Call entries endpoint with combinations of:
   - `?habit_id=...`
   - `?from_date=...&to_date=...`
   - `?sort=-date,value`
   - `?fields=id,value,date`
2. Compare normal pagination vs cursor pagination behavior.
3. Send an invalid field in `fields` and inspect returned validation error.

