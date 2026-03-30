# 01 - REST Introduction

## Learning Goals

By the end of this chapter, you should be able to explain:
- What REST means in practical API design
- How this project maps business concepts to resources
- Where the project sits in the Richardson Maturity Model
- How API-first thinking appears in this codebase

## REST in One Practical Sentence

REST is about modeling business entities as resources and using standard HTTP semantics to interact with them.

In this project, examples of resources are:
- `habits`
- `entries`
- `tags`
- `users`
- `entries/imports` (job resources)

## Resource-Oriented API Design in DevHabit

### Snippet 1: Resource Routes

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`, `TagsController.cs`, `EntriesController.cs`

```csharp
[ApiController]
[Route("api/habits")] // Resource collection route
public sealed class HabitsController(...) : ControllerBase
{
    [HttpGet]            // GET /api/habits
    [HttpPost]           // POST /api/habits
    [HttpGet("{id}")]   // GET /api/habits/{id}
    [HttpPut("{id}")]   // PUT /api/habits/{id}
    [HttpPatch("{id}")] // PATCH /api/habits/{id}
    [HttpDelete("{id}")]// DELETE /api/habits/{id}
}
```

Why this is REST-friendly:
- URL identifies the resource.
- HTTP method identifies the operation.

### Snippet 2: Child Resource Pattern

Source: `src/DevHabit.Api/Controllers/HabitTagsController.cs`

```csharp
[Route("/api/habits/{habitId}/tags")] // Child resource under parent habit
public sealed class HabitTagsController(ApplicationDbContext dbContext) : ControllerBase
{
    [HttpPut]                 // Replace/update tag set for a habit
    [HttpDelete("{tagId}")]  // Remove a specific relationship
}
```

Why this is important:
- Resource hierarchy expresses ownership/context naturally.

## Richardson Maturity Model (Applied)

Quick summary:
- Level 0: one endpoint
- Level 1: multiple resources
- Level 2: proper HTTP methods/status codes
- Level 3: hypermedia (HATEOAS)

DevHabit status:
- Strong Level 2
- Partial/meaningful Level 3 (HATEOAS links implemented for major endpoints)

### Snippet 3: HATEOAS Media Types

Source: `src/DevHabit.Api/Common/Hateoas/CustomMediaTypes.cs`

```csharp
public const string HateoasJson = "application/vnd.dev-habit.hateoas+json";
public const string HateoasJsonV1 = "application/vnd.dev-habit.hateoas.v1+json";
public const string HateoasJsonV2 = "application/vnd.dev-habit.hateoas.v2+json";
```

Interpretation:
- API can return hypermedia-driven representations when requested via `Accept`.

## API-First Mindset in This Repository

Even without a separate contract repo, API-first ideas appear through:
- DTO-first request/response contracts
- Endpoint summaries/descriptions
- OpenAPI docs (Swagger + Scalar)
- Explicit API versioning configuration

### Snippet 4: Versioning Configuration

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
});
```

## Simple Analogy

Think of REST like a library:
- Resources are bookshelves (`/api/habits`, `/api/entries`).
- HTTP methods are actions (read, add, replace, update part, remove).
- Status codes are librarian responses (found, created, not found, invalid request).

## Common Pitfalls

- Designing endpoints around verbs in URLs (`/createHabit`) instead of resources.
- Using `POST` for everything because it "works".
- Ignoring content negotiation and versioning until it is too late.

## Practical Exercises

1. Inspect all controllers and list every top-level resource route.
2. Identify two endpoints that represent parent/child relationships.
3. Send the same request with `Accept: application/json` and with HATEOAS media type, and compare response shape.

## Next Chapter

Continue with [02 - Building REST APIs: CRUD and Persistence](./02-building-rest-apis-crud-and-persistence.md).
