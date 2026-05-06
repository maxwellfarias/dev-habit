# 06 - HATEOAS, Content Negotiation, Versioning, and Change Management

## Goal

Understand how `DevHabit` gives clients richer responses and safer API evolution by using:

- HATEOAS links
- content negotiation through the `Accept` header
- API versioning
- practical change-management patterns

By the end of this module, you should be able to explain why the same endpoint can return different representations depending on what the client asks for.

## Course Topics Covered

- Hypermedia As The Engine Of Application State
- Quick code refactoring
- Implementing HATEOAS
- Content negotiation
- API versioning
- Implementing API versioning
- API change management

## Where This Appears In The Repository

The most useful files for this chapter are:

- `src/DevHabit.Api/Common/Hateoas/CustomMediaTypes.cs`
- `src/DevHabit.Api/Common/Hateoas/HateoasHelpers.cs`
- `src/DevHabit.Api/Common/Hateoas/LinkRelations.cs`
- `src/DevHabit.Api/Dtos/Common/AcceptHeaderDto.cs`
- `src/DevHabit.Api/Dtos/Common/LinkDto.cs`
- `src/DevHabit.Api/Services/LinkService.cs`
- `src/DevHabit.Api/Extensions/HateoasExtensions.cs`
- `src/DevHabit.Api/DependencyInjection.cs`
- `src/DevHabit.Api/Controllers/HabitsController.cs`
- `src/DevHabit.Api/Controllers/UsersController.cs`
- `test/DevHabit.IntegrationTests/Tests/CrossCuttingTests.cs`
- `test/DevHabit.IntegrationTests/Tests/HabitsController/GetHabitsControllerTests.cs`
- `src/DevHabit.Api/Requests/habits.http`

## What HATEOAS Means In Simple Words

HATEOAS is one of the more advanced REST ideas.

The short version is:

- the server returns data
- and also returns links that tell the client what it can do next

Simple analogy:

- if a normal API response is a map picture
- a HATEOAS response is a map picture plus signposts like “next page”, “edit”, and “delete”

This helps clients discover actions instead of hardcoding every possible next step.

## Custom Media Types Define Representation Choices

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

What this code does:

- defines named media types for plain JSON and HATEOAS responses
- also defines version-specific media types

Why it matters:

- the response is not only “JSON”
- the media type tells the client what kind of JSON representation it is receiving

Course concept this teaches:

- media types describe representation semantics, not only file format

## The `Accept` Header Controls Representation

Source: `src/DevHabit.Api/Dtos/Common/AcceptHeaderDto.cs`

```csharp
public record AcceptHeaderDto
{
    [FromHeader(Name = "Accept")]
    public string? Accept { get; init; }
}
```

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

What this code does:

- reads the `Accept` header from the request
- decides whether the response should include HATEOAS links

Why it matters:

- the client chooses the representation it wants
- the server does not have to force the same response shape for every caller

Course concept this teaches:

- content negotiation means the client and server agree on the representation through headers

## The API Is Configured To Respect Content Negotiation

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddControllers(options =>
{
    options.ReturnHttpNotAcceptable = true;
})
.AddNewtonsoftJson(...);
```

What this code does:

- tells ASP.NET Core to reject unsupported `Accept` values instead of silently ignoring them

Why it matters:

- this makes content negotiation intentional
- the server does not pretend it can return a representation it does not support

Note:

- this repository clearly configures `406 Not Acceptable` behavior
- there is no dedicated integration test in the current snapshot that focuses only on `406`

## HATEOAS Links Use A Small, Explicit Contract

Source: `src/DevHabit.Api/Dtos/Common/LinkDto.cs`

```csharp
public sealed record LinkDto(
    string Href,
    string Rel,
    string Method);
```

Source: `src/DevHabit.Api/Common/Hateoas/LinkRelations.cs`

```csharp
public const string Self = "self";
public const string Create = "create";
public const string Update = "update";
public const string Patch = "partial-update";
public const string Delete = "delete";
public const string PreviousPage = "previous-page";
public const string NextPage = "next-page";
```

What this code does:

- defines the shape of each link
- centralizes the relation names used across the API

Why it matters:

- links stay consistent from one endpoint to another
- the client can reason about well-known relation names

## Link Generation Is Centralized In A Service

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

What this code does:

- generates links from ASP.NET Core route metadata
- avoids hardcoding URLs by string concatenation

Why it matters:

- if route definitions change, link generation stays safer

Course concept this teaches:

- link generation is easier to maintain when it is centralized

## Real HATEOAS Example In `HabitsController`

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
private ICollection<LinkDto> CreateLinksForHabit(string id, string? fields = null) =>
[
    _linkService.Create(nameof(GetHabit), LinkRelations.Self, HttpMethods.Get, new { id, fields }),
    _linkService.Create(nameof(UpdateHabit), LinkRelations.Update, HttpMethods.Put, new { id }),
    _linkService.Create(nameof(PatchHabit), LinkRelations.Patch, HttpMethods.Patch, new { id }),
    _linkService.Create(nameof(DeleteHabit), LinkRelations.Delete, HttpMethods.Delete, new { id }),
    _linkService.Create(
        endpointName: nameof(HabitTagsController.UpsertHabitTags),
        rel: LinkRelations.UpsertTags,
        method: HttpMethods.Put,
        values: new { habitId = id },
        controllerName: HabitTagsController.Name),
];
```

What this code does:

- defines which actions are relevant for a single habit resource
- includes both core CRUD links and a child-resource-related action

Why it matters:

- the client can discover possible next actions directly from the response

### Collection-Level Links

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
ICollection<LinkDto> links =
[
    _linkService.Create(nameof(GetHabits), LinkRelations.Self, HttpMethods.Get, new
    {
        q = parameters.SearchTerm,
        type = parameters.Type,
        status = parameters.Status,
        fields = parameters.Fields,
        sort = parameters.Sort,
        page = parameters.Page,
        page_size = parameters.PageSize,
    }),
    _linkService.Create(nameof(CreateHabit), LinkRelations.Create, HttpMethods.Post),
];
```

What this code does:

- gives the collection a `self` link
- gives the collection a `create` action
- can also add `previous-page` and `next-page` when needed

Why it matters:

- HATEOAS is not only for single-resource responses

## Quick Refactoring: HATEOAS Was Moved Into Reusable Extensions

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
        return result;
    }
    ...
}
```

What this code does:

- applies link-building logic outside the controller action body
- keeps the controller more focused on querying and business flow

Why it matters:

- this is a good example of a small, practical refactoring
- repeated cross-cutting behavior was extracted into one reusable place

Course concept this teaches:

- refactoring often means moving repeated logic into a focused abstraction

## Real Content Negotiation Example In Tests

Source: `test/DevHabit.IntegrationTests/Tests/CrossCuttingTests.cs`

```csharp
client.DefaultRequestHeaders.Accept.Clear();
client.DefaultRequestHeaders.Accept.Add(new(mediaType));

HttpResponseMessage response = await client.GetAsync(new Uri(Routes.HabitRoutes.GetAll, UriKind.Relative));

Assert.Equal(mediaType, response.Content.Headers.ContentType?.MediaType);
```

What this test proves:

- the API returns a representation whose content type matches the requested media type

Why it matters:

- content negotiation is not just configured; it is verified

## API Versioning Is Configured Explicitly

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

What this code does:

- sets a default version
- assumes a default when the client does not specify one
- reports available API versions
- reads versions from media types

Why it matters:

- the versioning strategy is clear instead of being accidental

Course concept this teaches:

- versioning is part of the API contract, not only documentation

## Same Route, Different Versions

The most visible versioning example is in `HabitsController`.

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
[HttpGet("{id}")]
[MapToApiVersion(1.0)]
public async Task<IActionResult> GetHabit(...)
{
    ...
    .Select(HabitQueries.ProjectToDtoWithTags())
    ...
}

[HttpGet("{id}")]
[ApiVersion(2.0)]
public async Task<IActionResult> GetHabitV2(...)
{
    ...
    .Select(HabitQueries.ProjectToDtoWithTagsV2())
    ...
}
```

What this code does:

- keeps the same route
- changes the representation depending on the requested API version

Why it matters:

- clients can migrate gradually instead of breaking all at once

## Versioned DTOs Show The Change Clearly

Source: `src/DevHabit.Api/Dtos/Habits/HabitWithTagsDto.cs`

```csharp
public required DateTime CreatedAtUtc { get; init; }
public DateTime? UpdatedAtUtc { get; init; }
public DateTime? LastCompletedAtUtc { get; init; }
```

Source: `src/DevHabit.Api/Dtos/Habits/HabitWithTagsDtoV2.cs`

```csharp
public required DateTime CreatedAt { get; init; }
public DateTime? UpdatedAt { get; init; }
public DateTime? LastCompletedAt { get; init; }
```

What this code does:

- shows a representation change between v1 and v2

Why it matters:

- versioning is easier to understand when you can point to a concrete field-level difference

## Real Versioning Test Example

Source: `test/DevHabit.IntegrationTests/Tests/HabitsController/GetHabitsControllerTests.cs`

```csharp
client.DefaultRequestHeaders.Accept.Clear();
client.DefaultRequestHeaders.Add("Accept", CustomMediaTypeNames.Application.HateoasJsonV2);

HttpResponseMessage response = await client.GetAsync(
    new Uri($"{EndpointRoute}/{createdHabit.Id}", UriKind.Relative));

Assert.Equal(HttpStatusCode.OK, response.StatusCode);
Assert.Equal(CustomMediaTypeNames.Application.HateoasJsonV2, response.Content.Headers.ContentType?.MediaType);
```

What this test proves:

- the client can request the v2 HATEOAS representation explicitly

## Another HATEOAS Example: The Current User Resource

Source: `src/DevHabit.Api/Controllers/UsersController.cs`

```csharp
[HttpGet("me")]
[Produces(MediaTypeNames.Application.Json, CustomMediaTypeNames.Application.HateoasJson)]
public async Task<IActionResult> GetCurrentUser(
    AcceptHeaderDto acceptHeaderDto,
    CancellationToken cancellationToken)
{
    ...
    if (HateoasHelpers.ShouldIncludeHateoas(acceptHeaderDto.Accept))
    {
        var result = DataShaper.ShapeData(user, CreateLinksForUser());
        return Ok(result);
    }

    return Ok(user);
}
```

What this code does:

- returns plain JSON or a HATEOAS representation for the same current-user resource

Why it matters:

- HATEOAS support is not limited to one controller

## Practical API Change Management In This Repository

This project demonstrates a practical change-management strategy:

- keep the old version available while adding a new one
- define version-specific media types
- isolate representation differences in DTO projections
- keep routes stable when possible
- expose available versions through versioning infrastructure

This is a good, realistic pattern for evolving APIs without forcing instant client rewrites.

## Repository Gap Note: Formal Deprecation Policy

Status: `Partially implemented in this repository`

What exists:

- versioned responses
- version-aware media types
- tests that prove negotiation works

What is not explicit yet:

- a documented deprecation or sunset policy
- dedicated response headers or documentation that announce version retirement dates

Why this matters:

- long-lived APIs usually need a formal lifecycle policy, not only multiple versions

## Common Mistakes

- Always returning HATEOAS links even when the client did not request them
- Hardcoding links by string instead of generating them from routes
- Introducing breaking response changes without a version strategy
- Treating media types as unimportant details
- Duplicating HATEOAS logic inside many controller actions instead of centralizing it

## Exercises

1. Open `CustomMediaTypes.cs` and list every media type the API currently defines.
2. Trace how `AcceptHeaderDto.Accept` affects the response path in `UsersController.GetCurrentUser`.
3. Open `HabitsController.GetHabit` and `GetHabitV2` and write down the main representation difference between v1 and v2.
4. Read `HateoasExtensions.cs` and explain why this refactoring makes controllers easier to maintain.
5. Send the same `GET /api/habits/{id}` request using plain JSON and `application/vnd.dev-habit.hateoas.v2+json`, then compare the response shape and content type.

## Summary

`DevHabit` uses advanced REST ideas in a practical way:

- HATEOAS adds discoverable next actions
- the `Accept` header controls which representation the client receives
- API versioning lets the same route evolve safely
- reusable extensions reduce duplicated HATEOAS logic

This repository already shows a solid foundation for change management, even though a formal deprecation policy is still a future improvement.
