# 05 - Searching, Filtering, Sorting, Pagination, and Data Shaping

## Goal

Understand how `DevHabit` supports practical read operations for real clients by letting them:

- search and filter collections
- choose sort order
- page through large results
- request only selected fields

By the end of this module, you should be able to explain how collection endpoints turn query parameters into efficient, flexible database queries.

## Course Topics Covered

- Supporting searching and filtering
- Supporting sorting
- Implementing pagination
- Supporting data shaping

## Where This Appears In The Repository

The most useful files for this chapter are:

- `src/DevHabit.Api/Controllers/HabitsController.cs`
- `src/DevHabit.Api/Controllers/TagsController.cs`
- `src/DevHabit.Api/Controllers/EntriesController.cs`
- `src/DevHabit.Api/Dtos/Habits/HabitsParameters.cs`
- `src/DevHabit.Api/Dtos/Entries/EntriesParameters.cs`
- `src/DevHabit.Api/Dtos/Tags/TagsParameters.cs`
- `src/DevHabit.Api/Dtos/Habits/HabitMappings.cs`
- `src/DevHabit.Api/Dtos/Entries/EntryMappings.cs`
- `src/DevHabit.Api/Dtos/Tags/TagMappings.cs`
- `src/DevHabit.Api/Extensions/QueryableExtensions.cs`
- `src/DevHabit.Api/Common/Sorting/SortMapping.cs`
- `src/DevHabit.Api/Common/Pagination/PaginationResult.cs`
- `src/DevHabit.Api/Common/DataShaping/DataShaper.cs`
- `src/DevHabit.Api/Extensions/HateoasExtensions.cs`
- `test/DevHabit.IntegrationTests/Tests/EntriesController/GetAllEntriesControllerTests.cs`
- `test/DevHabit.IntegrationTests/Tests/HabitsController/GetHabitsControllerTests.cs`
- `test/DevHabit.UnitTests/Common/DataShaping/DataShaperTests.cs`

## Why Query Features Matter

If an API always returns:

- every row
- every column
- one fixed order

then the client usually has to do too much work.

Real clients often need:

- “only habits with this status”
- “entries between these dates”
- “sort by value”
- “only return id, name, and date”
- “give me page 2 with 10 items”

This repository supports those needs directly in the API.

Simple analogy:

- filtering is like narrowing products in an online store
- sorting is choosing “lowest price first”
- pagination is the next-page button
- data shaping is choosing which columns to show in a table

## The Query Parameters Live In Dedicated DTOs

### Habits Query Parameters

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

### Entries Query Parameters

Source: `src/DevHabit.Api/Dtos/Entries/EntriesParameters.cs`

```csharp
public sealed record EntriesParameters : AcceptHeaderDto
{
    [FromQuery(Name = "habit_id")]
    public string? HabitId { get; init; }

    [FromQuery(Name = "from_date")]
    public DateOnly? FromDate { get; init; }

    [FromQuery(Name = "to_date")]
    public DateOnly? ToDate { get; init; }

    public string? Sort { get; init; }
    public string? Fields { get; init; }
    public EntrySource? Source { get; init; }

    [FromQuery(Name = "page_size")]
    public int PageSize { get; init; } = 10;
}
```

What these parameter objects do:

- define the public query options
- document the API surface
- centralize query-related inputs into named types

Why it matters:

- controllers stay easier to read
- query behavior becomes easier to validate and evolve

Course concept this teaches:

- collection-query contracts deserve their own types, just like body DTOs do

## Searching And Filtering In Controllers

### Filtering Habits

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
string? normalizedSearchTerm = searchTerm?.Trim().ToLowerInvariant();

ShapedPaginationResult<HabitDto> paginationResult = await _dbContext.Habits.AsNoTracking()
    .Where(x => x.UserId == userId)
    .Where(x =>
        normalizedSearchTerm == null ||
        x.Name.ToLower().Contains(normalizedSearchTerm) ||
        x.Description != null && x.Description.ToLower().Contains(normalizedSearchTerm))
    .Where(x => type == null || x.Type == type)
    .Where(x => status == null || x.Status == status)
    .SortByQueryString(sort, HabitMappings.SortMapping.Mappings)
    .Select(HabitQueries.ProjectToDto())
    .ToShapedPaginationResultAsync(page, pageSize, fields, cancellationToken);
```

What this code does:

- always filters by `userId`
- optionally filters by search term
- optionally filters by habit type
- optionally filters by habit status

Why it matters:

- every `.Where(...)` line adds another optional refinement
- the query remains composable instead of branching into many separate methods

Course concept this teaches:

- good query support is often built by composing optional filters into one pipeline

### Filtering Entries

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
    .ToShapedPaginationResultAsync(page, pageSize, fields, cancellationToken)
    .WithHateoasAsync(...);
```

What this code does:

- narrows results by habit, date range, source, and archive status

Why it matters:

- this is a very realistic collection endpoint
- clients can retrieve exactly the slice of data they need

### Integration Test Example: Filtering By Date Range

Source: `test/DevHabit.IntegrationTests/Tests/EntriesController/GetAllEntriesControllerTests.cs`

```csharp
HttpResponseMessage response = await client.GetAsync(
    new Uri($"{EndpointRoute}?from_date=2025-01-01&to_date=2025-02-01", UriKind.Relative));

PaginationResult<EntryDto>? result = await response.Content.ReadFromJsonAsync<PaginationResult<EntryDto>>();

Assert.Equal(2, result.Data.Count);
```

What this test proves:

- the API really filters entries by the provided date boundaries

## Sorting Uses Validated Sort Fields

### Sort Mappings

Source: `src/DevHabit.Api/Dtos/Entries/EntryMappings.cs`

```csharp
public static readonly SortMappingDefinition<EntryDto, Entry> SortMapping = new()
{
    Mappings = [
        new SortMapping(nameof(EntryDto.Id), nameof(Entry.Id)),
        new SortMapping(nameof(EntryDto.Value), nameof(Entry.Value)),
        new SortMapping(nameof(EntryDto.Date), nameof(Entry.Date)),
        new SortMapping(nameof(EntryDto.CreatedAtUtc), nameof(Entry.CreatedAtUtc)),
        new SortMapping(nameof(EntryDto.UpdatedAtUtc), nameof(Entry.UpdatedAtUtc)),
    ],
};
```

What this code does:

- defines which sort fields are publicly allowed
- maps public DTO field names to actual entity property names

Why it matters:

- the client can sort only by approved fields
- the API keeps control over what is exposed

### Sort Validation And Parsing

Source: `src/DevHabit.Api/Extensions/QueryableExtensions.cs`

```csharp
string[] sortFields = sortExpression
    .Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
    .Select(x => x.ToLowerInvariant())
    .ToArray();

if (!SortMapping.AreAllSortFieldsValid(mappings, sortFields))
{
    throw new ValidationException([new("sort", $"Sort value '{sortExpression}' is not valid")]);
}

...

return query.OrderBy(orderQuery);
```

Source: `src/DevHabit.Api/Common/Sorting/SortMapping.cs`

```csharp
public static bool AreAllSortFieldsValid(
    IEnumerable<SortMapping> mappings,
    IEnumerable<string> sortFields)
{
    HashSet<string> validFields = new(
        mappings.Select(m => m.SortField),
        StringComparer.OrdinalIgnoreCase);

    return sortFields
        .Select(x => x[0] == '-' ? x[1..] : x)
        .All(x => validFields.Contains(x));
}
```

What this code does:

- splits the sort expression
- supports descending sort with `-`
- validates every requested sort field
- only then builds the dynamic sort query

Why it matters:

- invalid sort requests are rejected early
- sorting stays flexible without becoming uncontrolled

Course concept this teaches:

- flexible query features should still be validated

### Integration Test Example: Sorting

Source: `test/DevHabit.IntegrationTests/Tests/EntriesController/GetAllEntriesControllerTests.cs`

```csharp
HttpResponseMessage response = await client.GetAsync(
    new Uri($"{EndpointRoute}?sort=value", UriKind.Relative));

PaginationResult<EntryDto>? result = await response.Content.ReadFromJsonAsync<PaginationResult<EntryDto>>();

Assert.Equal(5, result.Data.ElementAt(0).Value);
Assert.Equal(15, result.Data.ElementAt(1).Value);
Assert.Equal(25, result.Data.ElementAt(2).Value);
```

What this test proves:

- sorting by `value` actually changes the output order

## Pagination Returns Metadata, Not Just Items

### The Pagination Contract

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
}
```

What this code does:

- returns the items plus metadata about the result set

Why it matters:

- the client can build pagination UIs or workflows without guessing

### How Pagination Is Calculated

Source: `src/DevHabit.Api/Extensions/QueryableExtensions.cs`

```csharp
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
```

What this code does:

- calculates the total number of matching items
- skips earlier pages
- takes only the requested page size

Why it matters:

- paging happens after filters and sort are applied
- the result metadata stays consistent with the actual query

### Integration Test Example: Pagination

Source: `test/DevHabit.IntegrationTests/Tests/EntriesController/GetAllEntriesControllerTests.cs`

```csharp
HttpResponseMessage response = await client.GetAsync(
    new Uri($"{EndpointRoute}?page=1&page_size=2", UriKind.Relative));

PaginationResult<EntryDto>? result = await response.Content.ReadFromJsonAsync<PaginationResult<EntryDto>>();

Assert.Equal(2, result.Data.Count);
Assert.Equal(1, result.Page);
Assert.Equal(2, result.PageSize);
Assert.Equal(3, result.TotalCount);
Assert.Equal(2, result.TotalPages);
Assert.True(result.HasNextPage);
```

What this test proves:

- the endpoint returns both the page data and useful paging metadata

## Data Shaping Lets The Client Request Only Specific Fields

### The Core Data Shaping Logic

Source: `src/DevHabit.Api/Common/DataShaping/DataShaper.cs`

```csharp
public static ExpandoObject ShapeData<T>(
    T entity,
    string? fields = null,
    ICollection<LinkDto>? links = null)
{
    if (!AreAllFieldsValid<T>(fields))
    {
        throw new ValidationException([new("fields", $"Fields value '{fields}' is not valid")]);
    }

    HashSet<string> fieldsSet = fields?
        .Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
        .ToHashSet(StringComparer.OrdinalIgnoreCase) ?? [];

    PropertyInfo[] propertyInfos = GetFilteredProperties<T>(fieldsSet);
    ...
}
```

What this code does:

- validates the requested field names
- builds a dynamic object with only those properties
- supports case-insensitive field matching

Why it matters:

- the client can reduce payload size
- the API can support lighter, focused responses without creating a new DTO for every field combination

### Unit Test Example: Shaping Only Selected Fields

Source: `test/DevHabit.UnitTests/Common/DataShaping/DataShaperTests.cs`

```csharp
ExpandoObject result = DataShaper.ShapeData(dto, "id,name");

IDictionary<string, object?> dict = result;

Assert.Equal(2, dict.Count);
Assert.Equal(dto.Id, dict["Id"]);
Assert.Equal(dto.Name, dict["Name"]);
Assert.False(dict.ContainsKey("Description"));
Assert.False(dict.ContainsKey("Value"));
```

What this test proves:

- only the requested fields are returned

### Integration Test Example: Shaping Entry Results

Source: `test/DevHabit.IntegrationTests/Tests/EntriesController/GetAllEntriesControllerTests.cs`

```csharp
HttpResponseMessage response = await client.GetAsync(
    new Uri($"{EndpointRoute}?fields=id,value,date", UriKind.Relative));

PaginationResult<ExpandoObject>? result = await response.Content.ReadFromJsonAsync<PaginationResult<ExpandoObject>>();

Assert.True(item.ContainsKey("id"));
Assert.True(item.ContainsKey("value"));
Assert.True(item.ContainsKey("date"));
Assert.False(item.ContainsKey("notes"));
Assert.False(item.ContainsKey("source"));
```

What this test proves:

- data shaping works in real HTTP responses, not just in isolated unit tests

### Integration Test Example: Single-Resource Shaping

Source: `test/DevHabit.IntegrationTests/Tests/HabitsController/GetHabitsControllerTests.cs`

```csharp
HttpResponseMessage response = await client.GetAsync(
    new Uri($"{EndpointRoute}/{createdHabit.Id}?fields=id,name,tags", UriKind.Relative));

ExpandoObject? result = await response.Content.ReadFromJsonAsync<ExpandoObject>();

Assert.True(item.ContainsKey("id"));
Assert.True(item.ContainsKey("name"));
Assert.True(item.ContainsKey("tags"));
Assert.False(item.ContainsKey("description"));
Assert.False(item.ContainsKey("status"));
```

What this test proves:

- field selection also works on single-resource endpoints

## HATEOAS Can Be Added On Top Of Shaped Results

Source: `src/DevHabit.Api/Extensions/HateoasExtensions.cs`

```csharp
if (!HateoasHelpers.ShouldIncludeHateoas(acceptHeader))
{
    return result;
}

...

newExpando.TryAdd(HateoasPropertyNames.Links, itemLinksFactory(originalItem));
```

What this code does:

- keeps the shaped data
- optionally adds hypermedia links when the client requests a HATEOAS media type

Why it matters:

- representation shaping and hypermedia are separate concerns that can still work together

## Query Validation Still Applies

Query features are powerful, but they are not unlimited.

Examples:

- paging values are validated by dedicated validators
- sort fields are validated by `SortMapping`
- requested `fields` are validated by `DataShaper`

That means the API stays flexible without becoming unpredictable.

## Practical Examples You Can Try

The request files already give you a base to start from:

Source: `src/DevHabit.Api/Requests/entry.http`

```http
### Get Entries for a habit
GET {{devHabitApiHostAddress}}/api/entries
Authorization: Bearer {{token}}
Accept: application/vnd.dev-habit.hateoas+json

### Get Entries for a habit (Cursor Pagination)
GET {{devHabitApiHostAddress}}/api/entries/cursor?limit=5
Authorization: Bearer {{token}}
Accept: application/vnd.dev-habit.hateoas+json
```

Source: `src/DevHabit.Api/Requests/habits.http`

```http
### Get Habits
GET {{devHabitApiHostAddress}}/api/habits
Authorization: Bearer {{token}}
Accept: application/vnd.dev-habit.hateoas+json
```

You can extend those requests with:

- `?q=read`
- `?type=2`
- `?status=1`
- `?sort=name`
- `?sort=-date`
- `?page=1&page_size=2`
- `?fields=id,name`
- `?from_date=2025-01-01&to_date=2025-02-01`

## Common Mistakes

- Forgetting the ownership filter and accidentally returning another user’s data
- Applying paging before filters and sort
- Accepting arbitrary sort fields without validation
- Returning full payloads when a client only needs a few fields
- Treating collection endpoints as “just list everything” instead of designing them carefully

## Exercises

1. Open `EntriesController.GetEntries` and list every optional filter it supports.
2. Open `HabitMappings.SortMapping` and explain how public sort fields map to internal entity properties.
3. Trace `?sort=value` from the controller into `SortByQueryString(...)`.
4. Trace `?fields=id,value,date` from the controller into `DataShaper.ShapeCollectionData(...)`.
5. Send a few manual requests using combinations like `?q=`, `?sort=`, `?page=`, and `?fields=` and compare the returned shape with the code.

## Summary

`DevHabit` gives collection endpoints real query power:

- searching and filtering narrow the result set
- sorting controls the order
- pagination controls the size of the result window
- data shaping controls which properties are returned

These features work because the project combines:

- dedicated query parameter DTOs
- validator classes
- sort mapping definitions
- reusable query extensions
- shaped result helpers

This makes the API more useful to clients while still keeping behavior explicit and testable.
