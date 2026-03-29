# 08 - HATEOAS, Content Negotiation, and Versioning

## Goal

Understand how the API communicates next possible actions (HATEOAS), negotiates representations with `Accept` headers, and evolves safely via API versioning.

## Concepts Covered

- HATEOAS introduction and implementation
- Content negotiation
- API versioning and implementation
- Quick code refactoring for cross-cutting behavior
- API change management

## Code Walkthrough

### 1) Custom media types for HATEOAS and versioning

Source: `src/DevHabit.Api/Common/Hateoas/CustomMediaTypes.cs`

```csharp
internal static class CustomMediaTypeNames
{
    internal static class Application
    {
        public const string JsonV1 = "application/json;v=1";
        public const string JsonV2 = "application/json;v=2";
        public const string HateoasJson = "application/vnd.dev-habit.hateoas+json";
        public const string HateoasJsonV1 = "application/vnd.dev-habit.hateoas.v1+json";
        public const string HateoasJsonV2 = "application/vnd.dev-habit.hateoas.v2+json";
    }
}
```

Key point:

- Media type communicates representation semantics, not just format.

### 2) Content negotiation decision

Source: `src/DevHabit.Api/Common/Hateoas/HateoasHelpers.cs`

```csharp
internal static class HateoasHelpers
{
    public static bool ShouldIncludeHateoas(string? acceptHeader)
    {
        return acceptHeader is not null &&
            CustomMediaTypeNames.Application.HateoasMediaTypes.Contains(acceptHeader);
    }
}
```

Source: `src/DevHabit.Api/Dtos/Common/AcceptHeaderDto.cs`

```csharp
public record AcceptHeaderDto
{
    [FromHeader(Name = "Accept")]
    public string? Accept { get; init; }
}
```

Key point:

- Controller behavior changes based on requested media type.

### 3) HATEOAS link generation

Source: `src/DevHabit.Api/Services/LinkService.cs`

```csharp
public LinkDto Create(string endpointName, string rel, string method, object? values = null, string? controllerName = null)
{
    string? href = linkGenerator.GetUriByAction(
        httpContextAccessor.HttpContext!,
        endpointName,
        controllerName,
        values);

    return string.IsNullOrWhiteSpace(href)
        ? throw new InvalidOperationException("The provided endpoint name is invalid")
        : new(href, rel, method);
}
```

Key point:

- Links are generated from endpoint metadata, reducing hardcoded URL risk.

### 4) Refactored HATEOAS application via extension methods

Source: `src/DevHabit.Api/Extensions/HateoasExtensions.cs`

```csharp
public static async Task<ShapedPaginationResult<T>> WithHateoasAsync<T>(
    this Task<ShapedPaginationResult<T>> resultTask,
    HateoasPaginationOptions<T> options,
    CancellationToken cancellationToken = default)
{
    ...
    if (!HateoasHelpers.ShouldIncludeHateoas(acceptHeader))
    {
        return result; // No links when plain JSON is requested
    }
    ...
}
```

Key point:

- This is a small refactoring pattern: cross-cutting behavior is centralized in reusable extensions.

### 5) API versioning in one endpoint

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
[HttpGet("{id}")]
[MapToApiVersion(1.0)]
public async Task<IActionResult> GetHabit(string id, HabitParameters habitParameters, ...)
{
    ...
    .Select(HabitQueries.ProjectToDtoWithTags()) // v1 projection
    ...
}

[HttpGet("{id}")]
[ApiVersion(2.0)]
public async Task<IActionResult> GetHabitV2(string id, HabitParameters habitParameters, ...)
{
    ...
    .Select(HabitQueries.ProjectToDtoWithTagsV2()) // v2 projection
    ...
}
```

Key point:

- Same route, different representation version.

### 6) Versioning service configuration

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddApiVersioning(options =>
{
    options.DefaultApiVersion = new ApiVersion(1.0);
    options.AssumeDefaultVersionWhenUnspecified = true;
    options.ReportApiVersions = true;
    options.ApiVersionReader = ApiVersionReader.Combine(
        new MediaTypeApiVersionReader(),
        new MediaTypeApiVersionReaderBuilder()
            .Template("application/vnd.dev-habit.hateoas.v{version}+json")
            .Build());
})
.AddMvc()
.AddApiExplorer();
```

Key point:

- Version reading strategy is explicit and supports media-type versioning.

## API Change Management Strategy (What This Project Demonstrates)

- Keep old and new versions side-by-side while clients migrate.
- Use versioned media types and OpenAPI groups.
- Encapsulate projection differences in query mappings.
- Keep link relations stable where possible.

## Simple Analogy

HATEOAS is like an interactive museum map:

- You ask for an exhibit.
- The response includes arrows to "next room," "audio guide," "related exhibit."
- You do not guess URLs manually.

Versioning is museum map editions (`v1`, `v2`) while old visitors still use the older map.

## Common Pitfalls

- Returning HATEOAS links regardless of `Accept` header.
- Introducing breaking changes without a version strategy.
- Duplicating link-building code in every endpoint.
- Forgetting to expose each version in Swagger/Scalar docs.

## Quick Exercise

1. Call `GET /api/habits/{id}` using:
   - `Accept: application/json;v=1`
   - `Accept: application/json;v=2`
2. Compare field names from each version.
3. Call with `application/vnd.dev-habit.hateoas+json` and inspect returned `links`.

