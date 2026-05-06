# 01 - REST Introduction

## Goal

Understand the basic ideas of REST by using the real `DevHabit` API as the main example.

By the end of this module, you should understand:

- what REST means in simple words
- how this repository models resources
- how the Richardson Maturity Model applies here
- what "API-First" means in this project
- how to start exploring the API from a REST point of view

## Course Topics Covered

- Introducing REST
- Richardson Maturity Model
- API-First
- What we will build
- Project setup from a REST-learning point of view

## What REST Means In Simple Words

REST is a style for building web APIs around **resources**.

A resource is a thing your system cares about, such as:

- a habit
- an entry
- a tag
- a user profile

In REST:

- a URL identifies the resource
- an HTTP method says what you want to do
- JSON usually carries the request or response data
- each request should contain the information needed to process it

Simple analogy:

- the URL is the address
- the HTTP method is the action
- the JSON body is the document you send or receive

So instead of inventing custom commands like `/createHabitNow`, a REST API usually exposes a resource such as `/api/habits` and uses standard HTTP methods such as `GET` and `POST`.

## Where This Appears In The Repository

The strongest REST-related files in this repository are:

- `src/DevHabit.Api/Controllers/HabitsController.cs`
- `src/DevHabit.Api/Controllers/EntriesController.cs`
- `src/DevHabit.Api/Common/Hateoas/CustomMediaTypes.cs`
- `src/DevHabit.Api/Common/Hateoas/LinkRelations.cs`
- `src/DevHabit.Api/Services/LinkService.cs`
- `src/DevHabit.Api/Program.cs`
- `src/DevHabit.Api/DependencyInjection.cs`
- `src/DevHabit.Api/Requests/auth.http`
- `src/DevHabit.Api/Requests/habits.http`
- `src/DevHabit.Api/Requests/entry.http`

## How DevHabit Models Resources

One of the clearest examples is the habits controller.

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
[ApiController]
[Route("api/habits")]
[Authorize(Roles = Roles.Member)]
[RequireUserId]
[ApiVersion(1.0)]
[Produces(MediaTypeNames.Application.Json, CustomMediaTypeNames.Application.HateoasJson)]
public sealed class HabitsController(...) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> GetHabits(...) { ... }

    [HttpGet("{id}")]
    public async Task<IActionResult> GetHabit(...) { ... }

    [HttpPost]
    public async Task<ActionResult<HabitDto>> CreateHabit(...) { ... }
}
```

What this code does:

- declares `/api/habits` as a resource collection
- uses `GET` to read data
- uses `POST` to create a new habit
- uses `/api/habits/{id}` for one specific habit

Why it matters:

- This is classic resource-oriented design
- The URL names the resource
- The HTTP method names the action

Course concept this teaches:

- REST APIs are centered on nouns such as `habits`, not custom action verbs in the URL

The entries controller reinforces the same idea:

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
[Route("api/entries")]
public sealed class EntriesController(...) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> GetEntries(...) { ... }

    [HttpGet("cursor")]
    public async Task<IActionResult> GetEntriesCursor(...) { ... }

    [HttpGet("{id}")]
    public async Task<IActionResult> GetEntry(...) { ... }

    [HttpPost]
    public async Task<ActionResult<EntryDto>> CreateEntry(...) { ... }

    [HttpPost("batch")]
    public async Task<IActionResult> CreateEntryBatch(...) { ... }
}
```

What this code does:

- exposes a collection resource at `/api/entries`
- exposes a single entry at `/api/entries/{id}`
- adds specialized representations such as cursor-based pagination and batch creation

Why it matters:

- Real REST APIs often include more than basic CRUD
- The important question is whether the routes still describe meaningful resources and standardized HTTP behavior

Course concept this teaches:

- REST is not "only five endpoints"
- REST can support richer workflows while keeping resources and HTTP semantics clear

## REST Is Also About Representations

A resource is not the same thing as the exact JSON response you send back.

This repository uses DTOs to define those representations.

Source: `src/DevHabit.Api/Dtos/Habits/CreateHabitDto.cs`

```csharp
public sealed record CreateHabitDto
{
    public required string Name { get; init; }
    public string? Description { get; init; }
    public required HabitType Type { get; init; }
    public required FrequencyDto Frequency { get; init; }
    public required TargetDto Target { get; init; }
}
```

Source: `src/DevHabit.Api/Dtos/Habits/HabitDto.cs`

```csharp
public sealed record HabitDto
{
    public required string Id { get; init; }
    public required string Name { get; init; }
    public string? Description { get; init; }
    public required HabitType Type { get; init; }
    public required HabitStatus Status { get; init; }
    public required bool IsArchived { get; init; }
    public required DateTime CreatedAtUtc { get; init; }
}
```

Source: `src/DevHabit.Api/Entities/Habit.cs`

```csharp
public sealed class Habit
{
    public required string Id { get; set; }
    public required string UserId { get; set; }
    public required string Name { get; set; }
    public HabitStatus Status { get; set; }
    public bool IsArchived { get; set; }
    public required DateTime CreatedAtUtc { get; set; }
}
```

What this code does:

- separates request shape (`CreateHabitDto`)
- from response shape (`HabitDto`)
- from persistence model (`Habit`)

Why it matters:

- This separation makes the API safer and easier to evolve
- The database model can change without forcing the public API to change in the same way

Course concept this teaches:

- In REST, clients exchange **representations** of resources, not your internal database objects

## Richardson Maturity Model Applied To DevHabit

The Richardson Maturity Model is a simple way to measure how REST-like an API is.

### Level 0

One endpoint, one protocol tunnel, usually no clear resources.

This project is **not** at level 0.

### Level 1

Resources have distinct URLs.

Examples in this repository:

- `/api/habits`
- `/api/entries`
- `/api/tags`
- `/api/users/me`

So the project clearly reaches level 1.

### Level 2

The API uses standard HTTP methods and status codes correctly.

Examples:

- `GET /api/habits` reads habits
- `POST /api/habits` creates a habit
- `PUT /api/entries/{id}` updates an entry
- `DELETE /api/tags/{id}` removes a tag

This project strongly reaches level 2.

### Level 3

The API includes hypermedia links so clients can discover what to do next.

This project reaches a **meaningful but selective** version of level 3.

It does this through HATEOAS support.

Source: `src/DevHabit.Api/Common/Hateoas/LinkRelations.cs`

```csharp
public const string Self = "self";
public const string Create = "create";
public const string Update = "update";
public const string Delete = "delete";
public const string PreviousPage = "previous-page";
public const string NextPage = "next-page";
```

Source: `src/DevHabit.Api/Common/Hateoas/CustomMediaTypes.cs`

```csharp
public const string HateoasJson = "application/vnd.dev-habit.hateoas+json";
public const string HateoasJsonV1 = "application/vnd.dev-habit.hateoas.v1+json";
public const string HateoasJsonV2 = "application/vnd.dev-habit.hateoas.v2+json";
```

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

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
.ToShapedPaginationResultAsync(page, pageSize, fields, cancellationToken)
.WithHateoasAsync(new()
{
    ItemLinksFactory = x => CreateLinksForHabit(x.Id, fields),
    CollectionLinksFactory = x => CreateLinksForHabits(habitParameters, x.HasPreviousPage, x.HasNextPage),
    AcceptHeader = habitParameters.Accept,
}, cancellationToken);
```

What this code does:

- defines reusable link relation names such as `self` and `next-page`
- defines custom media types for hypermedia responses
- generates discoverable links
- adds those links only when the client requests a HATEOAS representation

Why it matters:

- The API does not only return data
- It can also return guidance about what the client can do next

Course concept this teaches:

- DevHabit is strongly level 2 and partially, but meaningfully, level 3
- HATEOAS is present, but it is opt-in through content negotiation

## API-First In This Project

API-First does **not** always mean "we designed everything in a separate tool before writing code."

In this repository, API-First is more practical than formal.

You can see that in three places:

1. DTOs define the external request and response shapes.
2. API versioning is configured deliberately.
3. OpenAPI/Swagger support is built into the application.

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

builder.Services.AddSwaggerGen();
```

What this code does:

- defines how clients request API versions
- exposes version information to API explorers
- enables Swagger document generation

Why it matters:

- These are signs that the API contract matters as a first-class concern
- The project is not only "whatever the database happens to expose"

Course concept this teaches:

- This repository follows a practical API-First mindset
- It is not a fully separate contract-first workflow, but the public API contract is still treated seriously

## What We Will Build In This Repository

From a REST point of view, `DevHabit` is a habit-tracking API with several resource families:

- habits
- tags
- entries
- users
- authentication tokens
- GitHub integration endpoints
- entry import jobs

From `Program.cs` and `DependencyInjection.cs`, we can also see important platform capabilities:

- validation and Problem Details
- JWT authentication
- rate limiting
- versioning
- background jobs
- OpenAPI documentation
- ETag-based caching support

So this is not a toy project.  
It is a fairly complete API for learning both basic and advanced REST concepts.

## Project Setup From A REST Learning Point Of View

To study REST in this project, the fastest workflow is:

1. run the API
2. register a user
3. log in
4. call a protected resource

Source: `src/DevHabit.Api/Requests/auth.http`

```http
### Register a User
POST {{devHabitApiHostAddress}}/api/auth/register
Accept: application/json
Content-Type: application/json

### Login a User
POST {{devHabitApiHostAddress}}/api/auth/login
Accept: application/json
Content-Type: application/json
```

Source: `src/DevHabit.Api/Requests/habits.http`

```http
### Get Habits
GET {{devHabitApiHostAddress}}/api/habits
Authorization: Bearer {{token}}
Accept: application/vnd.dev-habit.hateoas+json
```

Source: `src/DevHabit.Api/Requests/entry.http`

```http
### Create an entry for a habit
POST {{devHabitApiHostAddress}}/api/entries
Authorization: Bearer {{token}}
Accept: application/json
Content-Type: application/json
Idempotency-Key: 7c748a4c-4277-4851-b128-be35a6e631d3
```

What these files do:

- show the API in the same order a real client would use it
- show authentication first
- show protected resource access after login
- show that some advanced behaviors, such as HATEOAS and idempotency, are controlled through headers

Why it matters:

- REST is easier to understand when you move through real requests
- It helps you connect the theory to a real request/response flow

Course concept this teaches:

- REST is not only about controller code
- It is about the contract that the client and server share

## `Program.cs` Shows The REST Surface Is Intentional

Source: `src/DevHabit.Api/Program.cs`

```csharp
app.UseSwagger();
app.UseSwaggerUI();
app.MapScalarApiReference();

app.UseExceptionHandler();
app.UseAuthentication();
app.UseAuthorization();
app.UseRateLimiter();
app.UseEtagCaching();

app.MapControllers();
```

What this code does:

- exposes API documentation
- centralizes exception handling
- enables auth and authorization
- enables rate limiting and ETag caching
- maps controller-based endpoints

Why it matters:

- A REST API is more than CRUD methods
- The request pipeline also shapes how clients experience the API

Course concept this teaches:

- REST in production includes discoverability, security, errors, and performance concerns

## Common Misunderstandings

- "REST just means returning JSON."
  REST is about resources, HTTP semantics, representations, and constraints.

- "If the URL has a noun, the API is automatically great."
  A resource-oriented URL is important, but status codes, headers, and consistency matter too.

- "API-First means there must be a separate design repository."
  Not always. In this project, API-First is visible through DTOs, versioning, and OpenAPI support.

- "HATEOAS must appear in every response to count."
  Not in this repository. Here it is negotiated through media types.

- "REST and security are separate topics."
  They are connected. A REST API still needs authentication, authorization, validation, and change management.

## Exercises

1. Open `HabitsController` and list which routes are collection routes and which are single-resource routes.
2. Open `EntriesController` and explain why `/api/entries/cursor` still belongs to the `entries` resource family.
3. Compare `CreateHabitDto`, `HabitDto`, and `Habit`. Write one sentence for the purpose of each type.
4. Send the `Get Habits` request once with `Accept: application/json` and once with `Accept: application/vnd.dev-habit.hateoas+json`. Predict the difference before checking the code.
5. Explain, in your own words, why this repository is clearly level 2 and meaningfully level 3 on the Richardson scale.

## Summary

REST in `DevHabit` is not just a theory chapter.  
You can see it directly in the code:

- controllers model resources such as habits and entries
- URLs identify collections and single resources
- HTTP methods communicate intent
- DTOs define resource representations
- media types and link generation add HATEOAS support
- versioning and OpenAPI show a practical API-First mindset

The next modules will take these ideas and turn them into concrete implementation details such as HTTP methods, status codes, CRUD flows, and persistence.
