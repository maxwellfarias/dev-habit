# 05 - HATEOAS, Content Negotiation, Versioning, and Change Management

## Learning Goals

By the end of this chapter, you should understand:
- How HATEOAS is implemented in DevHabit
- How clients switch representations using `Accept`
- How API versioning works with media types
- How versioning supports safer API change management

## HATEOAS Essentials

HATEOAS means response payloads include links describing possible next actions.

In this project:
- HATEOAS is opt-in via media type.
- Link generation is centralized.
- Pagination responses can contain collection and item links.

## Custom Media Types

### Snippet 1: Representation Contracts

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

### Snippet 2: Should Include Links?

Source: `src/DevHabit.Api/Common/Hateoas/HateoasHelpers.cs`

```csharp
public static bool ShouldIncludeHateoas(string? acceptHeader)
{
    return acceptHeader is not null &&
        CustomMediaTypeNames.Application.HateoasMediaTypes.Contains(acceptHeader);
}
```

## Link Generation Service

### Snippet 3: Building Hypermedia Links

Source: `src/DevHabit.Api/Services/LinkService.cs`

```csharp
public LinkDto Create(
    string endpointName,
    string rel,
    string method,
    object? values = null,
    string? controllerName = null)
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

## HATEOAS Injection for Collections

### Snippet 4: Extension for Pagination Results

Source: `src/DevHabit.Api/Extensions/HateoasExtensions.cs`

```csharp
public static async Task<ShapedPaginationResult<T>> WithHateoasAsync<T>(
    this Task<ShapedPaginationResult<T>> resultTask,
    HateoasPaginationOptions<T> options,
    CancellationToken cancellationToken = default)
{
    var (itemLinksFactory, collectionLinksFactory, acceptHeader) = options;

    ShapedPaginationResult<T> result = await resultTask;

    if (!HateoasHelpers.ShouldIncludeHateoas(acceptHeader))
    {
        return result; // Return without links when media type does not request HATEOAS
    }

    ...
}
```

## API Versioning Setup

### Snippet 5: Versioning Registration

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

### Snippet 6: Versioned Endpoints in Controller

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
[ApiVersion(1.0)]
public sealed class HabitsController(...) : ControllerBase
{
    [HttpGet("{id}")]
    [MapToApiVersion(1.0)]
    public async Task<IActionResult> GetHabit(...) { ... }

    [HttpGet("{id}")]
    [ApiVersion(2.0)]
    public async Task<IActionResult> GetHabitV2(...) { ... }
}
```

What changed in v2 example:
- Timestamp fields rename from `CreatedAtUtc` to `CreatedAt`, etc. (`HabitWithTagsDtoV2`).

## Change Management Strategy in This Project

Current strategy:
- Keep previous contract alive (v1).
- Add v2 representation for changes.
- Use media type negotiation to opt into new representation.
- Keep docs versioned via API explorer + Swagger/Scalar configuration.

## Simple Analogy

Think of API versioning like publishing a second edition of a book:
- Old edition still exists for existing readers.
- New edition improves structure/content.
- The cover (media type/version) tells which one the reader asked for.

## Common Pitfalls

- Introducing breaking changes in-place without versioning.
- Generating links in each endpoint manually instead of a centralized service.
- Returning HATEOAS links for every request even when client did not request them.

## Practical Exercises

1. Call `GET /api/habits/{id}` with `Accept: application/vnd.dev-habit.hateoas.v1+json` and v2 media type, then compare payload fields.
2. Trace one response that includes collection-level and item-level links.
3. Add a temporary experimental relation in `LinkRelations` and surface it in one endpoint locally.

## Next Chapter

Continue with [06 - Authentication and Authorization](./06-authentication-and-authorization.md).
