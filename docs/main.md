# 00 - Introduction and Learning Strategy

## Goal

Learn how to study the `DevHabit` repository like a complete course, even if you do not watch the original video lessons.

By the end of this module, you should know:

- what this written guide replaces
- where to start in the codebase
- how to practice while reading
- which files matter most for a beginner

## Course Topics Covered

- Agenda, instructor, and course structure replacement
- How to use this written course
- Recommended study order
- How to read the codebase
- How to use `.http` files, tests, and setup instructions while learning

## What This Module Replaces

In the original course, the introduction explains the agenda, the structure of the lessons, and how to study effectively.

This written guide replaces that experience with something more practical:

- the repository becomes your classroom
- the source code becomes your main teaching material
- the request files and tests become your exercises

Think of this module as your learning map before the real technical chapters begin.

## Who This Guide Is For

This guide was written for you if one or more of these are true:

- you know basic programming, but C# and .NET still feel new
- you understand the idea of HTTP requests and responses, but REST still feels abstract
- you want to learn by reading real code instead of only reading framework documentation
- you prefer a slower, clearer explanation than a fast video lesson

You do **not** need to be an advanced ASP.NET Core developer before starting.

## Where To Look In The Repository First

If you are new to the project, do not try to read every file from top to bottom. That usually creates confusion.

Start with these areas:

| Path | Why it matters |
|---|---|
| `README.md` | Explains what the project does and how to run it |
| `src/DevHabit.Api/Program.cs` | Shows the application pipeline from startup to endpoint mapping |
| `src/DevHabit.Api/DependencyInjection.cs` | Shows which services and framework features are enabled |
| `src/DevHabit.Api/Controllers` | Shows the public HTTP surface of the API |
| `src/DevHabit.Api/Dtos` | Shows the request and response contracts |
| `src/DevHabit.Api/Requests` | Gives ready-to-run HTTP examples |
| `test/DevHabit.FunctionalTests` | Shows complete end-to-end usage flows |
| `.github/workflows/pipeline.yml` | Shows how the project is validated automatically |

If you only remember one idea from this section, remember this:

> Start from the outside of the system and move inward.

In practice, that means:

1. `README.md`
2. `Program.cs`
3. controllers
4. DTOs
5. services and database code
6. tests

## Step 1: Start With The Root README

The root `README.md` gives you the fastest high-level overview of the project.

It tells you:

- what the API is for
- which technologies are used
- how to run the project
- where the learning documentation lives

Example commands from `README.md`:

```bash
docker compose up -d
dotnet run --project src/DevHabit.Api
```

What this does:

- `docker compose up -d` starts the support services, such as PostgreSQL
- `dotnet run --project src/DevHabit.Api` starts the ASP.NET Core API project

Why it matters:

- Beginners often try to understand code before they can run the project
- Running the API early makes the code much easier to understand

Course concept this teaches:

- A real API project is not just source code
- It also includes infrastructure, configuration, documentation, and a practical workflow

## Step 2: Treat `Program.cs` As The Front Door

If the repository were a building, `Program.cs` would be the front door and traffic coordinator.

Source: `src/DevHabit.Api/Program.cs`

```csharp
var builder = WebApplication.CreateBuilder(args);

builder.AddApiServices();
builder.AddErrorHandling();
builder.AddDatabase();
builder.AddObservability();
builder.AddApplicationServices();
builder.AddAuthenticationServices();
builder.AddBackgroundJobs();
builder.AddCorsPolicy();
builder.AddRateLimiting();

var app = builder.Build();

app.UseSwagger();
app.UseSwaggerUI();
app.MapScalarApiReference();

app.UseAuthentication();
app.UseAuthorization();
app.UseRateLimiter();
app.UseEtagCaching();

app.MapControllers();
```

What this code does:

- creates the web application
- registers features such as database access, authentication, and rate limiting
- builds the middleware pipeline
- maps controller endpoints

Why it matters:

- This file shows the main capabilities of the API before you study any individual controller
- It helps you answer an important beginner question: "What kind of application is this?"

Course concept this teaches:

- ASP.NET Core applications are built from configured services plus an HTTP request pipeline

## Step 3: Use `DependencyInjection.cs` As Your Architecture Map

`Program.cs` tells you **that** services exist.  
`DependencyInjection.cs` tells you **which** services exist and how they are configured.

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddControllers(options =>
{
    options.ReturnHttpNotAcceptable = true;
})
.AddNewtonsoftJson(options =>
{
    options.SerializerSettings.ContractResolver = new CamelCasePropertyNamesContractResolver();
});

builder.Services.AddApiVersioning(options =>
{
    options.DefaultApiVersion = new ApiVersion(1.0);
    options.AssumeDefaultVersionWhenUnspecified = true;
    options.ReportApiVersions = true;
});

builder.Services.AddProblemDetails(...);
builder.Services.AddSwaggerGen();
builder.Services.AddAuthentication(...).AddJwtBearer(...);
builder.Services.AddQuartz(...);
builder.Services.AddRateLimiter(...);
```

What this code does:

- enables controllers and JSON formatting
- enables API versioning
- enables Problem Details for errors
- enables Swagger/OpenAPI
- enables JWT authentication
- enables background jobs and rate limiting

Why it matters:

- This is one of the best files for understanding the project's architecture quickly
- It also shows which course topics are really implemented in the repository

Course concept this teaches:

- Dependency injection is a central pattern in ASP.NET Core
- Most cross-cutting behavior is registered once and then used across the whole app

## Step 4: Use The Request Files As Your Lab

The `.http` files inside `src/DevHabit.Api/Requests` are one of the most beginner-friendly parts of the repository.

They show real requests you can send without writing a custom client application.

Source: `src/DevHabit.Api/Requests/auth.http`

```http
### Register a User
POST {{devHabitApiHostAddress}}/api/auth/register
Accept: application/json
Content-Type: application/json

{
  "name": "TestUser",
  "email": "test@mail.com",
  "password": "Az123456!",
  "confirmationPassword": "Az123456!"
}
```

Source: `src/DevHabit.Api/Requests/habits.http`

```http
### Get Habits
GET {{devHabitApiHostAddress}}/api/habits
Authorization: Bearer {{token}}
Accept: application/vnd.dev-habit.hateoas+json
```

What these files do:

- show real endpoints
- show required headers
- show request bodies
- show the order in which common actions happen

Why they matter:

- They remove guesswork
- They help you move from "I understand the code" to "I can actually call the API"

Course concept this teaches:

- API learning should be interactive
- Reading and sending requests together is much more effective than reading alone

## Step 5: Use Functional Tests To Learn Full User Flows

Many beginners avoid tests because they look advanced.  
In this project, functional tests are one of the best learning tools.

Source: `test/DevHabit.FunctionalTests/Tests/HabitEntryFlowTests.cs`

```csharp
// Step 1: Register a new user
HttpResponseMessage registerResponse = await client.PostAsJsonAsync(Routes.AuthRoutes.Register, registerUserDto);

// Step 2: Login to get the token
HttpResponseMessage loginResponse = await client.PostAsJsonAsync(Routes.AuthRoutes.Login, loginUserDto);

// Step 3: Create a habit
HttpResponseMessage createHabitResponse = await client.PostAsJsonAsync(Routes.HabitRoutes.Create, createHabitDto);

// Step 4: Create first entry
client.DefaultRequestHeaders.Add(IdempotencyKeyHeader, Guid.NewGuid().ToString());
HttpResponseMessage createFirstEntryResponse = await client.PostAsJsonAsync(Routes.EntryRoutes.Create, createFirstEntryDto);

// Step 6: Get all entries and verify
HttpResponseMessage getEntriesResponse = await client.GetAsync(
    new Uri($"{Routes.EntryRoutes.GetAll}?habit_id={createdHabit.Id}", UriKind.Relative));
```

What this code does:

- acts like a real client
- registers a user
- logs in
- uses the JWT token
- creates resources
- reads them back and verifies results

Why it matters:

- It shows the API from a user's point of view
- It connects isolated endpoints into one realistic story

Course concept this teaches:

- Good API design is easier to understand when you see complete workflows, not just isolated methods

## Step 6: Read The CI Pipeline As A Quality Checklist

A beginner-friendly way to understand project expectations is to inspect the automated pipeline.

Source: `.github/workflows/pipeline.yml`

```yaml
- name: Restore
  run: dotnet restore DevHabit.slnx

- name: Build
  run: dotnet build DevHabit.slnx -c Release --no-restore --nologo

- name: Test
  run: dotnet test DevHabit.slnx -c Release --no-restore --no-build --nologo --verbosity quiet

- name: Publish
  run: dotnet publish src/DevHabit.Api -c Release --no-restore --no-build --nologo
```

What this pipeline does:

- restores dependencies
- builds the solution
- runs tests
- publishes the API

Why it matters:

- It shows what "finished work" means in this repository
- It reminds you that professional projects are validated by automation, not only by manual testing

Course concept this teaches:

- Real API development includes build quality, test quality, and deployment readiness

## Recommended Reading Order

Use this order if you want the smoothest learning path:

1. Read this module.
2. Read [01 - REST Introduction](./01-rest-introduction.md).
3. Open `src/DevHabit.Api/Program.cs`.
4. Open one controller, preferably `HabitsController`.
5. Open the matching DTOs in `src/DevHabit.Api/Dtos`.
6. Run the matching `.http` request file.
7. Read one functional test that uses the same feature.

This order works well because it moves from:

- broad overview
- to real HTTP surface
- to request and response contracts
- to implementation details
- to automated verification

## Suggested Hands-On Workflow

Use this small routine while reading each module:

1. Read the explanation in the guide.
2. Open the referenced source file.
3. Run or inspect the related `.http` request.
4. Predict what the API should return.
5. Compare your expectation with the controller and DTO code.
6. Check the tests to confirm your understanding.

If you do this consistently, you will learn much faster than by passively reading.

## Beginner Pitfalls

- Reading every folder at once instead of starting with the API surface
- Confusing entities with DTOs
- Ignoring headers such as `Authorization` and `Accept`
- Skipping the request files and only reading controller code
- Treating tests as "extra" material instead of learning material
- Trying to memorize framework syntax before understanding the request flow

## Practice Checklist

Before moving to the next module, make sure you can answer these questions:

- [ ] What is the purpose of `Program.cs`?
- [ ] Why is `DependencyInjection.cs` useful when learning the architecture?
- [ ] Where do you look for real example requests?
- [ ] Which test file shows a complete register -> login -> create -> read flow?
- [ ] What is the difference between a controller, a DTO, and a service in this project?

## Summary

You do not need the course videos to start learning from this repository effectively.

The most productive approach is:

- begin with the root README
- treat `Program.cs` as the application entry map
- use `DependencyInjection.cs` to understand system capabilities
- use `.http` files as a practice lab
- use functional tests to understand complete user journeys

Now that you know **how** to study the project, the next module explains **what kind of API** this project is trying to build: a REST API.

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

# DevHabit Course Guide

This guide is a written replacement for the video course that inspired this project.  
It teaches REST API design and implementation by walking through the real `DevHabit` codebase, step by step, in beginner-friendly English.

Repository snapshot used for this guide:

- Date: April 2, 2026
- Main API project: `src/DevHabit.Api`
- Test projects: `test/DevHabit.UnitTests`, `test/DevHabit.IntegrationTests`, `test/DevHabit.FunctionalTests`

## Who This Guide Is For

- Developers with little experience in C# and .NET
- Developers who prefer learning from code and documentation instead of videos
- Developers who want to understand how a production-style REST API is organized in ASP.NET Core

## How To Use This Guide

1. Read the modules in order.
2. Keep the codebase open while reading.
3. Run the API and the `.http` request files as you study.
4. Compare documentation examples with the real controller, DTO, and service code.
5. Use the exercises at the end of each module to confirm understanding.

## Available Modules

1. [00 - Introduction and Learning Strategy](./00-introduction-and-learning-strategy.md)
2. [01 - REST Introduction](./01-rest-introduction.md)
3. [02 - HTTP Methods, Status Codes, REST Design, and EF Core](./02-http-methods-status-codes-rest-design-and-ef-core.md)
4. [03 - CRUD Operations With Real Resources](./03-crud-operations-with-real-resources.md)
5. [04 - Validation, Problem Details, and Exception Handling](./04-validation-problem-details-and-exception-handling.md)
6. [05 - Searching, Filtering, Sorting, Pagination, and Data Shaping](./05-searching-filtering-sorting-pagination-and-data-shaping.md)
7. [06 - HATEOAS, Content Negotiation, Versioning, and Change Management](./06-hateoas-content-negotiation-versioning-and-change-management.md)
8. [07 - Authentication, Identity, JWT, and Refresh Tokens](./07-authentication-identity-jwt-and-refresh-tokens.md)

## Planned Next Modules

The next batches will expand this guide with:

- Advanced REST API concerns, testing, and documentation

## Suggested Local Workflow

```bash
docker compose up -d
dotnet run --project src/DevHabit.Api
```

Then use the request files in `src/DevHabit.Api/Requests` or the generated API UIs:

- Swagger UI
- Scalar API Reference

## Guide Principles

- Every module should use real examples from this repository.
- Explanations should stay simple without becoming shallow.
- Missing course topics will be clearly marked when the repository does not implement them.
- Exercises should be practical and tied to the project, not generic theory.

# 02 - HTTP Methods, Status Codes, REST Design, and EF Core

## Goal

Understand how `DevHabit` turns REST ideas into real ASP.NET Core code by using:

- the correct HTTP methods
- meaningful HTTP status codes
- resource-oriented route design
- Entity Framework Core for persistence

By the end of this module, you should be able to read a controller action and explain:

- what HTTP operation it represents
- which status codes it can return
- how it talks to the database
- why the route design is REST-friendly

## Course Topics Covered

- HTTP methods
- HTTP status codes
- Designing REST APIs - best practices
- Introducing the database and EF Core

## Where This Appears In The Repository

The most useful files for this chapter are:

- `src/DevHabit.Api/Controllers/HabitsController.cs`
- `src/DevHabit.Api/Controllers/TagsController.cs`
- `src/DevHabit.Api/Controllers/EntriesController.cs`
- `src/DevHabit.Api/DependencyInjection.cs`
- `src/DevHabit.Api/Database/ApplicationDbContext.cs`
- `src/DevHabit.Api/Database/ApplicationIdentityDbContext.cs`
- `src/DevHabit.Api/Database/Configurations/HabitConfiguration.cs`
- `src/DevHabit.Api/Database/Configurations/TagConfiguration.cs`
- `src/DevHabit.Api/Extensions/DatabaseExtensions.cs`
- `test/DevHabit.IntegrationTests/Tests/TagsController/CreateTagsControllerTests.cs`
- `test/DevHabit.IntegrationTests/Tests/HabitsController/PatchHabitsControllerTests.cs`

## HTTP Methods In Real Controllers

HTTP methods are the most visible part of a REST API.  
They tell the server what kind of operation the client wants to perform.

### `GET`: Read Data

Source: `src/DevHabit.Api/Controllers/TagsController.cs`

```csharp
[HttpGet]
[ProducesResponseType<PaginationResult<TagDto>>(StatusCodes.Status200OK)]
[ProducesResponseType(StatusCodes.Status400BadRequest)]
public async Task<IActionResult> GetTags(
    TagsParameters tagsParameters,
    IValidator<TagsParameters> validator,
    CancellationToken cancellationToken)
{
    string userId = HttpContext.GetUserId();

    await validator.ValidateAndThrowAsync(tagsParameters, cancellationToken);

    ShapedPaginationResult<TagDto> result = await _dbContext.Tags.AsNoTracking()
        .Where(x => x.UserId == userId)
        .Select(TagQueries.ProjectToDto())
        .ToShapedPaginationResultAsync(...)
        .WithHateoasAsync(...);

    return Ok(result);
}
```

What this code does:

- receives a read-only request
- validates query parameters
- queries the database
- returns a `200 OK` response with data

Why it matters:

- `GET` should not create or modify resources
- this controller uses `AsNoTracking()` because the query is read-only

Course concept this teaches:

- `GET` is for retrieval, and EF Core queries can be optimized differently when no update is needed

### `POST`: Create Data

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
[HttpPost]
[ProducesResponseType<HabitDto>(StatusCodes.Status201Created)]
[ProducesResponseType(StatusCodes.Status400BadRequest)]
public async Task<ActionResult<HabitDto>> CreateHabit(
    CreateHabitDto createHabitDto,
    AcceptHeaderDto acceptHeaderDto,
    IValidator<CreateHabitDto> validator,
    CancellationToken cancellationToken)
{
    string userId = HttpContext.GetUserId();

    await validator.ValidateAndThrowAsync(createHabitDto, cancellationToken);

    Habit habit = createHabitDto.ToEntity(userId);

    _dbContext.Habits.Add(habit);

    await _dbContext.SaveChangesAsync(cancellationToken);

    HabitDto habitDto = habit.ToDto();

    return CreatedAtAction(nameof(GetHabit), new { id = habitDto.Id }, habitDto);
}
```

What this code does:

- validates the incoming body
- maps the DTO into an entity
- adds it to EF Core
- saves it to the database
- returns `201 Created`

Why it matters:

- `POST` usually means “create a new resource under this collection”
- `CreatedAtAction(...)` gives the client a location for the new resource

Course concept this teaches:

- `POST` is the standard method for creating collection items

### `PUT`: Replace or Update A Resource

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
[HttpPut("{id}")]
[ProducesResponseType(StatusCodes.Status204NoContent)]
[ProducesResponseType(StatusCodes.Status404NotFound)]
public async Task<IActionResult> UpdateHabit(
    string id,
    UpdateHabitDto updateHabitDto,
    IValidator<UpdateHabitDto> validator,
    CancellationToken cancellationToken)
{
    string userId = HttpContext.GetUserId();

    await validator.ValidateAndThrowAsync(updateHabitDto, cancellationToken);

    Habit? habit = await _dbContext.Habits
        .FirstOrDefaultAsync(x => x.Id == id && x.UserId == userId, cancellationToken);

    if (habit is null)
    {
        return NotFound();
    }

    habit.UpdateFromDto(updateHabitDto);

    await _dbContext.SaveChangesAsync(cancellationToken);

    return NoContent();
}
```

What this code does:

- looks up the existing resource
- returns `404 Not Found` if it does not exist
- updates the entity
- persists the change
- returns `204 No Content`

Why it matters:

- `PUT` is used when the client sends the new state of the resource
- `204` is a good choice when the update succeeds and the server does not need to send the resource back

Course concept this teaches:

- update operations should be explicit and predictable

### `PATCH`: Partially Update A Resource

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
[HttpPatch("{id}")]
[ProducesResponseType(StatusCodes.Status204NoContent)]
[ProducesResponseType(StatusCodes.Status400BadRequest)]
[ProducesResponseType(StatusCodes.Status404NotFound)]
public async Task<IActionResult> PatchHabit(
    string id,
    JsonPatchDocument<HabitDto> patchDocument,
    CancellationToken cancellationToken)
{
    Habit? habit = await _dbContext.Habits
        .FirstOrDefaultAsync(x => x.Id == id && x.UserId == userId, cancellationToken);

    if (habit is null)
    {
        return NotFound();
    }

    HabitDto habitDto = habit.ToDto();
    patchDocument.ApplyTo(habitDto, ModelState);

    if (!TryValidateModel(habitDto))
    {
        throw new ValidationException(...);
    }

    habit.Name = habitDto.Name;
    habit.Description = habitDto.Description;
    habit.UpdatedAtUtc = DateTime.UtcNow;

    await _dbContext.SaveChangesAsync(cancellationToken);

    return NoContent();
}
```

What this code does:

- loads the existing habit
- applies patch operations to a DTO representation
- validates the result
- copies the new values back to the entity

Why it matters:

- `PATCH` is useful when the client wants to send only the changes
- partial updates still need validation

Course concept this teaches:

- `PATCH` is not “skip validation”; it is “update only part of the resource”

### `DELETE`: Remove A Resource

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
[HttpDelete("{id}")]
[ProducesResponseType(StatusCodes.Status204NoContent)]
[ProducesResponseType(StatusCodes.Status404NotFound)]
public async Task<IActionResult> DeleteEntry(string id, CancellationToken cancellationToken)
{
    string userId = HttpContext.GetUserId();

    Entry? entry = await _dbContext.Entries
        .FirstOrDefaultAsync(x => x.Id == id && x.UserId == userId, cancellationToken);

    if (entry is null)
    {
        return NotFound();
    }

    _dbContext.Entries.Remove(entry);

    await _dbContext.SaveChangesAsync(cancellationToken);

    return NoContent();
}
```

What this code does:

- finds the target resource
- removes it from the context
- commits the deletion

Why it matters:

- `DELETE` should clearly communicate resource removal
- `204 No Content` is a clean response when the deletion succeeds

Course concept this teaches:

- a delete operation is usually simple, but it still needs ownership and existence checks

## Status Codes Used In DevHabit

HTTP status codes are the API’s short, official answer to the client.

Here are the most important ones you will meet in this repository:

| Status Code | Meaning in DevHabit | Typical example |
|---|---|---|
| `200 OK` | The request succeeded and returns data | `GET /api/tags`, `GET /api/entries`, login success |
| `201 Created` | A new resource was created | `POST /api/habits`, `POST /api/tags`, `POST /api/entries` |
| `204 No Content` | The operation succeeded and no body is returned | `PUT`, `PATCH`, `DELETE`, archive/unarchive |
| `400 Bad Request` | The request is invalid | validator failures, malformed patch, missing related habit |
| `401 Unauthorized` | Missing or invalid authentication | protected route without valid token |
| `403 Forbidden` | The user is authenticated but lacks permission | admin-only or restricted authorization cases |
| `404 Not Found` | The target resource does not exist | update/delete/get by unknown ID |
| `409 Conflict` | The request breaks a uniqueness rule | duplicate tag name |
| `412 Precondition Failed` | ETag concurrency check failed | update with stale `If-Match` |
| `429 Too Many Requests` | The caller exceeded rate limits | throttled requests in limited endpoints |

### Real Test Example: `201 Created`

Source: `test/DevHabit.IntegrationTests/Tests/TagsController/CreateTagsControllerTests.cs`

```csharp
HttpResponseMessage response = await client.PostAsJsonAsync(EndpointRoute, createDto);

Assert.Equal(HttpStatusCode.Created, response.StatusCode);

Uri? locationHeader = response.Headers.Location;
Assert.NotNull(locationHeader);
```

What this code does:

- sends a create request
- confirms the API returned `201 Created`
- confirms the `Location` header exists

Why it matters:

- this is strong evidence that the controller is using REST-friendly creation behavior

Course concept this teaches:

- good APIs do not only return the right JSON; they also return the right status and headers

### Real Test Example: `400 Bad Request`, `404 Not Found`, `409 Conflict`

Source: `test/DevHabit.IntegrationTests/Tests/TagsController/CreateTagsControllerTests.cs`

```csharp
Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
...
Assert.Equal(HttpStatusCode.Conflict, response.StatusCode);
```

Source: `test/DevHabit.IntegrationTests/Tests/HabitsController/PatchHabitsControllerTests.cs`

```csharp
Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
```

What this code does:

- verifies invalid input returns `400`
- verifies duplicate data returns `409`
- verifies missing resources return `404`

Why it matters:

- different failure cases should not all collapse into the same generic response

Course concept this teaches:

- status codes are part of the API contract, not an afterthought

## REST Design Best Practices You Can See Here

### 1. Collection Routes And Item Routes Are Separate

Examples:

- `/api/habits`
- `/api/habits/{id}`
- `/api/tags`
- `/api/tags/{id}`

Why it matters:

- the route structure clearly distinguishes “many” from “one”

### 2. Use Nouns For Resources

Examples:

- `habits`
- `entries`
- `tags`

Why it matters:

- URLs represent resources, not custom command names

### 3. Use Query String For Retrieval Options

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
    .ToShapedPaginationResultAsync(page, pageSize, fields, cancellationToken);
```

What this code does:

- uses query parameters for filtering, sorting, paging, and field selection

Why it matters:

- clients can ask for different views of the same resource collection without changing the route itself

Course concept this teaches:

- query string parameters are the normal place for collection retrieval options

### 4. Return Explicit Status Metadata

Source: `src/DevHabit.Api/Controllers/TagsController.cs`

```csharp
[ProducesResponseType<TagDto>(StatusCodes.Status201Created)]
[ProducesResponseType(StatusCodes.Status400BadRequest)]
[ProducesResponseType(StatusCodes.Status409Conflict)]
```

What this code does:

- documents the main outcomes of the endpoint directly on the action

Why it matters:

- it helps both readers and tooling understand the contract

Course concept this teaches:

- good API design includes self-documenting controller metadata

## Introducing EF Core In This Project

Entity Framework Core is the library that lets this project work with PostgreSQL using C# objects instead of writing raw SQL for every operation.

Simple analogy:

- your C# entity classes are one language
- your database tables are another language
- EF Core is the translator between them

## Database Registration

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddDbContext<ApplicationDbContext>(options => options
    .UseNpgsql(builder.Configuration.GetConnectionString("Database"), npgsqlOptions =>
        npgsqlOptions.MigrationsHistoryTable(HistoryRepository.DefaultTableName, Schemas.Application))
    .UseSnakeCaseNamingConvention());

builder.Services.AddDbContext<ApplicationIdentityDbContext>(options => options
    .UseNpgsql(builder.Configuration.GetConnectionString("Database"), npgsqlOptions =>
        npgsqlOptions.MigrationsHistoryTable(HistoryRepository.DefaultTableName, Schemas.Identity))
    .UseSnakeCaseNamingConvention());
```

What this code does:

- registers two EF Core contexts
- connects both to PostgreSQL
- uses snake_case naming conventions
- stores migration history separately for each schema

Why it matters:

- application data and identity/authentication data are intentionally separated

Course concept this teaches:

- real systems often use more than one `DbContext` when responsibilities differ

## The Main Application `DbContext`

Source: `src/DevHabit.Api/Database/ApplicationDbContext.cs`

```csharp
public sealed class ApplicationDbContext(DbContextOptions<ApplicationDbContext> options)
    : DbContext(options)
{
    public DbSet<Habit> Habits => Set<Habit>();
    public DbSet<Entry> Entries => Set<Entry>();
    public DbSet<Tag> Tags => Set<Tag>();
    public DbSet<HabitTag> HabitTags => Set<HabitTag>();
    public DbSet<User> Users => Set<User>();
    public DbSet<GitHubAccessToken> GitHubAccessTokens => Set<GitHubAccessToken>();
    public DbSet<EntryImportJob> EntryImportJobs => Set<EntryImportJob>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.HasDefaultSchema(Schemas.Application);

        modelBuilder.ApplyConfiguration(new HabitConfiguration());
        modelBuilder.ApplyConfiguration(new EntryConfiguration());
        modelBuilder.ApplyConfiguration(new TagConfiguration());
    }
}
```

What this code does:

- defines which entity sets belong to the application database
- applies configuration classes
- places the tables in the application schema

Why it matters:

- `DbContext` is the main EF Core unit for querying and saving data

Course concept this teaches:

- EF Core persistence starts with entities plus a context that knows how to map them

## The Identity `DbContext`

Source: `src/DevHabit.Api/Database/ApplicationIdentityDbContext.cs`

```csharp
public sealed class ApplicationIdentityDbContext(DbContextOptions<ApplicationIdentityDbContext> options)
    : IdentityDbContext(options)
{
    public DbSet<RefreshToken> RefreshTokens => Set<RefreshToken>();

    protected override void OnModelCreating(ModelBuilder builder)
    {
        base.OnModelCreating(builder);

        builder.HasDefaultSchema(Schemas.Identity);
        builder.Entity<IdentityUser>().ToTable("asp_net_users");
        builder.Entity<IdentityRole>().ToTable("asp_net_roles");
    }
}
```

What this code does:

- extends ASP.NET Core Identity persistence
- stores auth-related tables in a separate schema
- adds refresh tokens to the identity side of the data model

Why it matters:

- security and application data are related, but not the same concern

Course concept this teaches:

- persistence design is part of architecture, not just storage

## Entity Configuration With Fluent API

Source: `src/DevHabit.Api/Database/Configurations/HabitConfiguration.cs`

```csharp
public void Configure(EntityTypeBuilder<Habit> builder)
{
    builder.HasKey(x => x.Id);

    builder.Property(x => x.Id).HasMaxLength(500);
    builder.Property(x => x.UserId).HasMaxLength(500);
    builder.Property(x => x.Name).HasMaxLength(100);
    builder.Property(x => x.Description).HasMaxLength(500);

    builder.OwnsOne(x => x.Frequency);
    builder.OwnsOne(x => x.Target, targetBuilder =>
    {
        targetBuilder.Property(x => x.Unit).HasMaxLength(100);
    });

    builder.OwnsOne(x => x.Milestone);

    builder.HasOne<User>()
        .WithMany()
        .HasForeignKey(x => x.UserId);

    builder.HasMany(x => x.Tags)
        .WithMany()
        .UsingEntity<HabitTag>();
}
```

What this code does:

- defines primary keys
- adds length limits
- maps owned objects such as `Frequency` and `Target`
- maps relationships

Why it matters:

- many important rules live in configuration, not only inside the entity class

Course concept this teaches:

- EF Core Fluent API is how you control the database shape in detail

Source: `src/DevHabit.Api/Database/Configurations/TagConfiguration.cs`

```csharp
builder.HasIndex(x => new { x.UserId, x.Name }).IsUnique();
```

What this code does:

- enforces unique tag names per user at the database level

Why it matters:

- some business rules should be protected in the database, not only in controller logic

Course concept this teaches:

- a robust API usually validates rules in more than one layer

## Migrations And Startup Persistence Workflow

Source: `src/DevHabit.Api/Extensions/DatabaseExtensions.cs`

```csharp
public static async Task ApplyMigrationsAsync(this WebApplication app)
{
    await app.ApplyMigrationsAsync<ApplicationDbContext>();
    await app.ApplyMigrationsAsync<ApplicationIdentityDbContext>();
}
```

Source: `src/DevHabit.Api/Program.cs`

```csharp
if (app.Environment.IsDevelopment())
{
    await app.ApplyMigrationsAsync();
    await app.SeedInitialDataAsync();
}
```

What this code does:

- applies migrations automatically in development
- seeds the initial roles

Why it matters:

- the database can stay synchronized with the code during local development

Course concept this teaches:

- persistence includes schema evolution, not only querying and saving

You can also see the generated migration files in:

- `src/DevHabit.Api/Migrations/Application`
- `src/DevHabit.Api/Migrations/Identity`

## How CRUD And EF Core Connect

When you read a controller, the persistence flow usually looks like this:

1. receive the HTTP request
2. validate the input
3. query the database with EF Core
4. add, update, or remove entities
5. call `SaveChangesAsync()`
6. return the correct HTTP status code

That same pattern appears all over `DevHabit`.

## Common Mistakes

- Using `POST` for every write operation
- Returning `200 OK` for create, update, and delete without thinking
- Forgetting `CreatedAtAction(...)` on create endpoints
- Exposing EF Core entities directly as public API contracts
- Forgetting `AsNoTracking()` on read-only queries
- Treating database configuration as “optional cleanup” instead of part of the design

## Exercises

1. Open `TagsController.GetTags` and list every step between receiving the request and returning `Ok(result)`.
2. Compare `CreateHabit`, `UpdateHabit`, `PatchHabit`, and `DeleteEntry`. Write the HTTP method and expected success status code for each one.
3. Open `ApplicationDbContext` and name every `DbSet` in the main application database.
4. Open `HabitConfiguration` and identify one key rule, one property limit, and one relationship mapping.
5. Open one migration file in `src/DevHabit.Api/Migrations/Application` and connect it to the entity or configuration that likely produced it.

## Summary

This repository uses HTTP methods intentionally:

- `GET` reads data
- `POST` creates resources
- `PUT` updates resource state
- `PATCH` applies partial updates
- `DELETE` removes resources

It also uses status codes intentionally:

- `200`, `201`, and `204` for success
- `400`, `404`, `409`, and others for specific failure cases

Under the surface, EF Core handles the persistence layer through:

- registered `DbContext` types
- entity and configuration classes
- migrations
- `SaveChangesAsync()` as the commit point

The next module will apply these ideas directly to complete CRUD flows for habits, tags, and entries.

# 03 - CRUD Operations With Real Resources

## Goal

See how full CRUD flows are implemented in `DevHabit` by following real resources from request to response.

By the end of this module, you should be able to explain how this project handles:

- reading collections and single resources
- creating new resources
- updating existing resources
- partially updating a resource with `PATCH`
- deleting resources safely

## Course Topics Covered

- Getting resources - `GET`
- Creating resources - `POST`
- Updating resources - `PUT`
- Partially updating resources - `PATCH`
- Deleting resources - `DELETE`
- Adding another resource

## Where This Appears In The Repository

This module mainly uses:

- `src/DevHabit.Api/Controllers/HabitsController.cs`
- `src/DevHabit.Api/Controllers/TagsController.cs`
- `src/DevHabit.Api/Controllers/EntriesController.cs`
- `src/DevHabit.Api/Requests/habits.http`
- `src/DevHabit.Api/Requests/tags.http`
- `src/DevHabit.Api/Requests/entry.http`
- `test/DevHabit.FunctionalTests/Tests/HabitEntryFlowTests.cs`
- `test/DevHabit.IntegrationTests/Tests/TagsController/CreateTagsControllerTests.cs`
- `test/DevHabit.IntegrationTests/Tests/HabitsController/PatchHabitsControllerTests.cs`

## A Simple Way To Think About CRUD

CRUD means:

- **Create** a resource
- **Read** a resource
- **Update** a resource
- **Delete** a resource

In `DevHabit`, those ideas are not only theoretical.  
They appear repeatedly across resource types such as:

- habits
- tags
- entries

This is useful because once you understand one resource well, the others feel much more familiar.

## 1. Getting Resources With `GET`

### Read A Collection

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
[HttpGet]
[ProducesResponseType<PaginationResult<HabitDto>>(StatusCodes.Status200OK)]
[ProducesResponseType(StatusCodes.Status400BadRequest)]
public async Task<IActionResult> GetHabits(
    HabitsParameters habitParameters,
    IValidator<HabitsParameters> validator,
    DevHabitMetrics devHabitMetrics,
    CancellationToken cancellationToken)
{
    string userId = HttpContext.GetUserId();

    await validator.ValidateAndThrowAsync(habitParameters, cancellationToken);

    ShapedPaginationResult<HabitDto> paginationResult = await _dbContext.Habits.AsNoTracking()
        .Where(x => x.UserId == userId)
        .Select(HabitQueries.ProjectToDto())
        .ToShapedPaginationResultAsync(...)
        .WithHateoasAsync(...);

    return Ok(paginationResult);
}
```

What this code does:

- reads all habits that belong to the current user
- applies filters, paging, and shaping
- returns `200 OK`

Why it matters:

- collection reads often do more than “select everything”
- real APIs usually add filtering, paging, and sorting even for simple list endpoints

Course concept this teaches:

- `GET` collection endpoints are often the entry point for browsing resources

### Read A Single Resource

Source: `src/DevHabit.Api/Controllers/TagsController.cs`

```csharp
[HttpGet("{id}")]
[ProducesResponseType<TagDto>(StatusCodes.Status200OK)]
[ProducesResponseType(StatusCodes.Status404NotFound)]
public async Task<IActionResult> GetTag(
    string id,
    TagParameters tagParameters,
    CancellationToken cancellationToken)
{
    string userId = HttpContext.GetUserId();

    ShapedResult<TagDto>? result = await _dbContext.Tags.AsNoTracking()
        .Where(x => x.Id == id && x.UserId == userId)
        .Select(TagQueries.ProjectToDto())
        .ToShapedFirstOrDefaultAsync(tagParameters.Fields, cancellationToken)
        .WithHateoasAsync(CreateLinksForTag(id, tagParameters.Fields), tagParameters.Accept, cancellationToken);

    return result is null ? NotFound() : Ok(result.Item);
}
```

What this code does:

- reads one tag by ID
- scopes it to the current user
- returns `404` if the resource is missing
- returns `200` with the tag if found

Why it matters:

- a single-resource endpoint should make the existence check obvious

Course concept this teaches:

- item endpoints usually follow the pattern: lookup -> not found check -> return representation

### Real Request Example

Source: `src/DevHabit.Api/Requests/habits.http`

```http
### Get Habits
GET {{devHabitApiHostAddress}}/api/habits
Authorization: Bearer {{token}}
Accept: application/vnd.dev-habit.hateoas+json
```

Source: `src/DevHabit.Api/Requests/tags.http`

```http
### Get Tag by Id
GET {{devHabitApiHostAddress}}/api/tags/{{tagId}}
Authorization: Bearer {{token}}
Accept: application/vnd.dev-habit.hateoas+json
```

What these requests do:

- show the collection pattern
- show the item pattern
- show that these routes are protected and require a token

## 2. Creating Resources With `POST`

### Create A Habit

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
[HttpPost]
[ProducesResponseType<HabitDto>(StatusCodes.Status201Created)]
[ProducesResponseType(StatusCodes.Status400BadRequest)]
public async Task<ActionResult<HabitDto>> CreateHabit(
    CreateHabitDto createHabitDto,
    AcceptHeaderDto acceptHeaderDto,
    IValidator<CreateHabitDto> validator,
    CancellationToken cancellationToken)
{
    string userId = HttpContext.GetUserId();

    await validator.ValidateAndThrowAsync(createHabitDto, cancellationToken);

    Habit habit = createHabitDto.ToEntity(userId);

    _dbContext.Habits.Add(habit);

    await _dbContext.SaveChangesAsync(cancellationToken);

    HabitDto habitDto = habit.ToDto();

    return CreatedAtAction(nameof(GetHabit), new { id = habitDto.Id }, habitDto);
}
```

What this code does:

- validates the incoming request body
- maps it to a `Habit` entity
- saves it
- returns the created resource

Why it matters:

- create flows are often the easiest place to understand DTO -> entity -> database -> DTO

Course concept this teaches:

- `POST` usually creates a new item inside a collection route

### Create A Tag With Conflict Handling

Source: `src/DevHabit.Api/Controllers/TagsController.cs`

```csharp
bool tagExists = await _dbContext.Tags
    .AnyAsync(x =>
        x.Name.ToLower() == createTagDto.Name.ToLower() &&
        x.UserId == userId,
    cancellationToken);

if (tagExists)
{
    return Problem(
        detail: $"The tag '{createTagDto.Name}' already exists",
        statusCode: StatusCodes.Status409Conflict);
}

_dbContext.Tags.Add(tag);
await _dbContext.SaveChangesAsync(cancellationToken);
```

What this code does:

- checks whether the tag would violate a business rule
- returns `409 Conflict` instead of silently duplicating data

Why it matters:

- create flows are often where business rules become visible

Course concept this teaches:

- `POST` is not only “insert row”; it is “create resource while respecting rules”

### Create An Entry That Depends On Another Resource

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
Habit? habit = await _dbContext.Habits
    .FirstOrDefaultAsync(x => x.Id == createEntryDto.HabitId && x.UserId == userId, cancellationToken);

if (habit is null)
{
    return Problem(
        detail: $"Habit with ID '{createEntryDto.HabitId}' does not exist",
        statusCode: StatusCodes.Status400BadRequest);
}

Entry entry = createEntryDto.ToEntity(userId);

_dbContext.Entries.Add(entry);

await _dbContext.SaveChangesAsync(cancellationToken);
```

What this code does:

- confirms the related habit exists first
- only then creates the entry

Why it matters:

- some resources depend on others
- the controller protects the API from orphaned or invalid data

Course concept this teaches:

- create flows often include resource relationship checks, not only body validation

### Real Request Example

Source: `src/DevHabit.Api/Requests/entry.http`

```http
### Create an entry for a habit
POST {{devHabitApiHostAddress}}/api/entries
Authorization: Bearer {{token}}
Accept: application/json
Content-Type: application/json
Idempotency-Key: 7c748a4c-4277-4851-b128-be35a6e631d3

{
  "habitId": "{{habitId}}",
  "value": 1,
  "notes": "This is a note",
  "date": "2025-06-05"
}
```

This request is especially useful because it shows:

- authorization
- request body structure
- resource dependency through `habitId`
- an idempotency header used by this API

## 3. Updating Resources With `PUT`

### Update A Tag

Source: `src/DevHabit.Api/Controllers/TagsController.cs`

```csharp
[HttpPut("{id}")]
[ProducesResponseType(StatusCodes.Status204NoContent)]
[ProducesResponseType(StatusCodes.Status404NotFound)]
[ProducesResponseType(StatusCodes.Status409Conflict)]
public async Task<IActionResult> UpdateTag(
    string id,
    UpdateTagDto updateTagDto,
    IValidator<UpdateTagDto> validator,
    CancellationToken cancellationToken)
{
    string userId = HttpContext.GetUserId();

    await validator.ValidateAndThrowAsync(updateTagDto, cancellationToken);

    Tag? tag = await _dbContext.Tags
        .FirstOrDefaultAsync(x => x.Id == id && x.UserId == userId, cancellationToken);

    if (tag is null)
    {
        return NotFound();
    }

    tag.UpdateFromDto(updateTagDto);

    await _dbContext.SaveChangesAsync(cancellationToken);

    return NoContent();
}
```

What this code does:

- validates the input
- loads the existing tag
- rejects missing resources
- updates the entity
- saves and returns `204`

Why it matters:

- this is the standard update pattern used throughout the project

Course concept this teaches:

- a strong `PUT` flow is usually: validate -> find -> check -> update -> save -> return `204`

### Update An Entry

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
[HttpPut("{id}")]
public async Task<IActionResult> UpdateEntry(
    string id,
    UpdateEntryDto updateEntryDto,
    IValidator<UpdateEntryDto> validator,
    CancellationToken cancellationToken)
{
    string userId = HttpContext.GetUserId();

    await validator.ValidateAndThrowAsync(updateEntryDto, cancellationToken);

    Entry? entry = await _dbContext.Entries
        .FirstOrDefaultAsync(x => x.Id == id && x.UserId == userId, cancellationToken);

    if (entry is null)
    {
        return NotFound();
    }

    entry.UpdateFromDto(updateEntryDto);

    await _dbContext.SaveChangesAsync(cancellationToken);

    return NoContent();
}
```

What this code does:

- shows the same pattern on another resource type

Why it matters:

- repeated patterns across controllers make APIs easier to learn and maintain

## 4. Partially Updating A Resource With `PATCH`

The most complete `PATCH` example in this project is on habits.

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
HabitDto habitDto = habit.ToDto();

patchDocument.ApplyTo(habitDto, ModelState);

if (!TryValidateModel(habitDto))
{
    throw new ValidationException(...);
}

habit.Name = habitDto.Name;
habit.Description = habitDto.Description;
habit.UpdatedAtUtc = DateTime.UtcNow;

await _dbContext.SaveChangesAsync(cancellationToken);

return NoContent();
```

What this code does:

- copies the current entity state into a DTO
- applies patch operations
- validates the patched DTO
- copies allowed changes back to the entity

Why it matters:

- this is safer than directly mutating the entity with arbitrary patch operations

Course concept this teaches:

- partial updates still need a disciplined workflow

### Real Request Example

Source: `src/DevHabit.Api/Requests/habits.http`

```http
### Partially Update Habit
PATCH {{devHabitApiHostAddress}}/api/habits/{{habitId}}
Authorization: Bearer {{token}}
Accept: application/json
Content-Type: application/json

[
  {
    "op": "replace",
    "path": "/name",
    "value": "Daily Coding (Update)"
  },
  {
    "op": "remove",
    "path": "/description"
  }
]
```

### Real Test Example

Source: `test/DevHabit.IntegrationTests/Tests/HabitsController/PatchHabitsControllerTests.cs`

```csharp
Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);
...
Assert.Equal(newHabitName, result.Name);
```

What this test does:

- confirms the patch request succeeds
- confirms the data actually changed afterwards

Why it matters:

- tests prove the CRUD flow works from outside the controller, not only by reading the code

## 5. Deleting Resources With `DELETE`

### Delete A Tag

Source: `src/DevHabit.Api/Controllers/TagsController.cs`

```csharp
[HttpDelete("{id}")]
[ProducesResponseType(StatusCodes.Status204NoContent)]
[ProducesResponseType(StatusCodes.Status404NotFound)]
public async Task<IActionResult> DeleteTag(
    string id,
    CancellationToken cancellationToken)
{
    string userId = HttpContext.GetUserId();

    Tag? tag = await _dbContext.Tags
        .FirstOrDefaultAsync(x => x.Id == id && x.UserId == userId, cancellationToken);

    if (tag is null)
    {
        return NotFound();
    }

    _dbContext.Tags.Remove(tag);

    await _dbContext.SaveChangesAsync(cancellationToken);

    return NoContent();
}
```

### Delete A Habit

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
Habit? habit = await _dbContext.Habits
    .FirstOrDefaultAsync(x => x.Id == id && x.UserId == userId, cancellationToken);

if (habit is null)
{
    return NotFound();
}

_dbContext.Habits.Remove(habit);

await _dbContext.SaveChangesAsync(cancellationToken);

return NoContent();
```

What this code does:

- confirms the resource exists
- removes it
- commits the change

Why it matters:

- delete flows are simple, but they still follow the same reliability pattern as other operations

Course concept this teaches:

- even “simple” CRUD should still be explicit, safe, and user-scoped

## Adding Another Resource

A good way to measure the quality of an API design is to ask:

> When we add another resource, do the patterns still feel consistent?

In `DevHabit`, the answer is mostly yes.

Compare these collection routes:

- `/api/habits`
- `/api/tags`
- `/api/entries`

Compare these create routes:

- `POST /api/habits`
- `POST /api/tags`
- `POST /api/entries`

Compare these delete routes:

- `DELETE /api/habits/{id}`
- `DELETE /api/tags/{id}`
- `DELETE /api/entries/{id}`

Why it matters:

- consistency is one of the reasons the codebase is teachable
- once you understand one controller, the others are easier to predict

Course concept this teaches:

- good REST design scales across resources

## End-To-End CRUD Story

One of the best ways to study CRUD is to follow a realistic sequence:

1. register
2. log in
3. create a habit
4. create entries for that habit
5. read the entries back

Source: `test/DevHabit.FunctionalTests/Tests/HabitEntryFlowTests.cs`

```csharp
HttpResponseMessage registerResponse = await client.PostAsJsonAsync(Routes.AuthRoutes.Register, registerUserDto);
HttpResponseMessage loginResponse = await client.PostAsJsonAsync(Routes.AuthRoutes.Login, loginUserDto);
HttpResponseMessage createHabitResponse = await client.PostAsJsonAsync(Routes.HabitRoutes.Create, createHabitDto);
HttpResponseMessage createFirstEntryResponse = await client.PostAsJsonAsync(Routes.EntryRoutes.Create, createFirstEntryDto);
HttpResponseMessage getEntriesResponse = await client.GetAsync(
    new Uri($"{Routes.EntryRoutes.GetAll}?habit_id={createdHabit.Id}", UriKind.Relative));
```

What this flow shows:

- CRUD does not happen in isolation
- resources often lead naturally to other resources
- entries depend on habits
- reads confirm writes

Why it matters:

- complete flows are easier to remember than isolated endpoint definitions

## Common Mistakes

- Treating `GET`, `POST`, `PUT`, `PATCH`, and `DELETE` as interchangeable
- Returning `200 OK` for creates instead of `201 Created`
- Forgetting to return `404` when an item does not exist
- Updating entities without validating the incoming DTO first
- Forgetting parent-resource checks, such as confirming a habit exists before creating an entry
- Thinking CRUD means “simple forever”; real CRUD often includes paging, filters, validation, and authorization

## Exercises

1. Trace the full flow of `CreateHabit` from `CreateHabitDto` to `CreatedAtAction(...)`.
2. Compare `GetTags` and `GetTag`. Write one sentence explaining the difference between collection retrieval and single-resource retrieval.
3. Open `EntriesController.CreateEntry` and list the exact checks that happen before `_dbContext.Entries.Add(entry)`.
4. Open `HabitsController.PatchHabit` and explain why the code patches a DTO first instead of patching the entity directly.
5. Use the request files to perform this manual flow: register -> login -> create habit -> create entry -> get entries.

## Summary

CRUD in `DevHabit` follows a consistent pattern across resources:

- `GET` returns collections or single items
- `POST` creates new resources
- `PUT` updates full resource state
- `PATCH` applies partial changes carefully
- `DELETE` removes resources after existence and ownership checks

The most important lesson is not only that CRUD exists.  
It is that each CRUD action has:

- a clear route
- a clear validation step
- a clear persistence step
- a clear HTTP response

The next modules will build on this by covering validation, Problem Details, exception handling, and more advanced resource behavior.

# 04 - Validation, Problem Details, and Exception Handling

## Goal

Understand how `DevHabit` protects itself from bad input and unexpected failures while still returning clear, client-friendly API responses.

By the end of this module, you should be able to explain:

- where validation rules live
- how controllers trigger validation
- how validation errors become Problem Details responses
- how unexpected exceptions are handled globally
- why this design keeps controllers simpler and responses more consistent

## Course Topics Covered

- REST API validation
- Problem Details
- Exception handling

## Where This Appears In The Repository

The most useful files for this chapter are:

- `src/DevHabit.Api/DependencyInjection.cs`
- `src/DevHabit.Api/Middlewares/ValidationExceptionHandler.cs`
- `src/DevHabit.Api/Middlewares/GlobalExceptionHandler.cs`
- `src/DevHabit.Api/Dtos/Entries/CreateEntryDtoValidator.cs`
- `src/DevHabit.Api/Dtos/Tags/CreateTagDtoValidator.cs`
- `src/DevHabit.Api/Dtos/Users/UpdateProfileDtoValidator.cs`
- `src/DevHabit.Api/Dtos/Habits/HabitsParametersValidator.cs`
- `src/DevHabit.Api/Controllers/EntriesController.cs`
- `src/DevHabit.Api/Controllers/HabitsController.cs`
- `test/DevHabit.IntegrationTests/Tests/CrossCuttingTests.cs`
- `test/DevHabit.IntegrationTests/Tests/HabitsController/CreateHabitsControllerTests.cs`
- `test/DevHabit.UnitTests/Dtos/Entries/CreateEntryDtoValidatorTests.cs`

## Why Validation Matters In A REST API

A REST API is a public boundary.  
That means clients can send:

- missing fields
- invalid values
- values in the wrong range
- inconsistent combinations of data

If the server accepts bad input too easily, the whole system becomes harder to trust.

Simple analogy:

- validation is the airport security check
- DTOs are the passengers arriving at the gate
- Problem Details is the official explanation of why entry was refused

## Validation Rules Live Near The Contract

This project uses FluentValidation.  
That means validation rules are placed in dedicated validator classes instead of being scattered through controllers.

### Example: Entry Creation Validation

Source: `src/DevHabit.Api/Dtos/Entries/CreateEntryDtoValidator.cs`

```csharp
public sealed class CreateEntryDtoValidator : AbstractValidator<CreateEntryDto>
{
    public CreateEntryDtoValidator()
    {
        RuleFor(x => x.HabitId)
            .NotEmpty()
            .WithMessage("Habit ID must not be empty");

        RuleFor(x => x.Value)
            .NotEmpty()
            .WithMessage("Value must not be empty")
            .GreaterThanOrEqualTo(0)
            .WithMessage("Value must be greater than or equal to 0");

        RuleFor(x => x.Date)
            .NotEmpty()
            .WithMessage("Date must not be empty")
            .Must(date => date <= DateOnly.FromDateTime(DateTime.UtcNow))
            .WithMessage("Date can not be in the future");
    }
}
```

What this code does:

- requires a habit ID
- requires a non-negative value
- rejects dates in the future

Why it matters:

- the controller does not need to manually check every field
- the rules stay close to the request contract

Course concept this teaches:

- validation belongs to the API contract, not just to controller implementation details

### Another Example: Tag Validation

Source: `src/DevHabit.Api/Dtos/Tags/CreateTagDtoValidator.cs`

```csharp
public sealed class CreateTagDtoValidator : AbstractValidator<CreateTagDto>
{
    public CreateTagDtoValidator()
    {
        RuleFor(x => x.Name)
            .NotEmpty()
            .WithMessage("Tag name must not be empty")
            .Length(3, 50)
            .WithMessage("Tag name must be between 3 and 50 characters");

        RuleFor(x => x.Description)
            .MaximumLength(50)
            .WithMessage("Tag description can not exceed 50 characters");
    }
}
```

What this code does:

- enforces a name length
- limits description length

Why it matters:

- different DTOs can have different rules without turning the controllers into large `if` blocks

### Query Parameter Validation Also Uses Validators

Source: `src/DevHabit.Api/Dtos/Habits/HabitsParametersValidator.cs`

```csharp
public sealed class HabitsParametersValidator : AbstractValidator<HabitsParameters>
{
    public HabitsParametersValidator()
    {
        RuleFor(x => x.Page)
            .GreaterThan(0)
            .WithMessage("Page must be greater than 0");

        RuleFor(x => x.PageSize)
            .InclusiveBetween(1, 50)
            .WithMessage("Page size must be between 1 and 50");
    }
}
```

What this code does:

- validates query string inputs such as paging options

Why it matters:

- validation is not only for JSON request bodies
- query strings are also part of the public API contract

## How Validators Become Available

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddValidatorsFromAssemblyContaining<IApiMarker>();
```

What this code does:

- scans the API assembly and registers validator classes automatically

Why it matters:

- new validators can be added without manual registration every time

Course concept this teaches:

- dependency injection keeps cross-cutting infrastructure centralized

## How Controllers Trigger Validation

The controller receives the validator through dependency injection and calls `ValidateAndThrowAsync(...)`.

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
public async Task<ActionResult<EntryDto>> CreateEntry(
    CreateEntryDto createEntryDto,
    AcceptHeaderDto acceptHeaderDto,
    IValidator<CreateEntryDto> validator,
    CancellationToken cancellationToken)
{
    string userId = HttpContext.GetUserId();

    await validator.ValidateAndThrowAsync(createEntryDto, cancellationToken);

    Habit? habit = await _dbContext.Habits
        .FirstOrDefaultAsync(x => x.Id == createEntryDto.HabitId && x.UserId == userId, cancellationToken);

    if (habit is null)
    {
        return Problem(
            detail: $"Habit with ID '{createEntryDto.HabitId}' does not exist",
            statusCode: StatusCodes.Status400BadRequest);
    }

    ...
}
```

What this code does:

- delegates shape/range validation to FluentValidation
- keeps controller logic focused on business flow
- performs an additional domain check after DTO validation

Why it matters:

- not every invalid request is the same kind of invalid
- DTO validation checks format and rules
- controller logic can still check relationships and business conditions

Course concept this teaches:

- validation often happens in layers

## Problem Details Is Registered Once For The Whole API

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddProblemDetails(options => options.CustomizeProblemDetails = context =>
{
    context.ProblemDetails.Extensions.TryAdd("requestId", context.HttpContext.TraceIdentifier);
});

builder.Services.AddExceptionHandler<ValidationExceptionHandler>();
builder.Services.AddExceptionHandler<GlobalExceptionHandler>();
```

What this code does:

- enables Problem Details support for the whole application
- adds a `requestId` extension to help with debugging
- registers two exception handlers

Why it matters:

- clients get a predictable error format
- support and debugging become easier because each failure includes request context

Course concept this teaches:

- error formatting should be centralized, not reinvented inside every controller

## Validation Exceptions Become Structured `400 Bad Request` Responses

Source: `src/DevHabit.Api/Middlewares/ValidationExceptionHandler.cs`

```csharp
if (exception is not ValidationException validationException)
{
    return false;
}

httpContext.Response.StatusCode = StatusCodes.Status400BadRequest;

ProblemDetailsContext context = new()
{
    HttpContext = httpContext,
    Exception = exception,
    ProblemDetails = new()
    {
        Detail = "One or more validation errors occurred.",
        Status = StatusCodes.Status400BadRequest,
    },
};

if (validationException.Errors.Any())
{
    Dictionary<string, string[]> errors = validationException.Errors
        .GroupBy(x => x.PropertyName)
        .ToDictionary(
            g => ToCamelCase(g.Key),
            g => g.Select(x => x.ErrorMessage).ToArray());

    context.ProblemDetails.Extensions.Add("errors", errors);
}
```

What this code does:

- catches FluentValidation exceptions
- turns them into an HTTP `400` response
- groups field-level errors into an `errors` object
- converts property names to camelCase so the response matches JSON conventions

Why it matters:

- clients receive machine-readable error information
- field names line up better with JSON payload names

Course concept this teaches:

- validation should produce helpful, structured feedback instead of vague strings

## Unexpected Exceptions Still Become Safe Responses

Source: `src/DevHabit.Api/Middlewares/GlobalExceptionHandler.cs`

```csharp
public ValueTask<bool> TryHandleAsync(
    HttpContext httpContext,
    Exception exception,
    CancellationToken cancellationToken)
{
    return problemDetailsService.TryWriteAsync(new()
    {
        HttpContext = httpContext,
        Exception = exception,
        ProblemDetails = new()
        {
            Title = "Internal Server Error",
            Detail = "An error occurred while processing your request.",
        },
    });
}
```

What this code does:

- acts as the fallback handler
- hides internal exception details from the client
- still returns a consistent Problem Details response

Why it matters:

- clients should not receive raw stack traces
- the API stays safer and more predictable

Course concept this teaches:

- exception handling is partly about security and partly about consistency

## The Request Pipeline Uses The Exception Handlers Globally

Source: `src/DevHabit.Api/Program.cs`

```csharp
app.UseExceptionHandler();
```

What this code does:

- activates the registered exception handling pipeline for all requests

Why it matters:

- controllers do not need custom `try/catch` blocks for common validation and failure formatting

## Problem Details In Real Tests

### Cross-Cutting Error Contract

Source: `test/DevHabit.IntegrationTests/Tests/CrossCuttingTests.cs`

```csharp
Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
Assert.Equal(MediaTypeNames.Application.ProblemJson, response.Content.Headers.ContentType?.MediaType);

Dictionary<string, object>? problem = await response.Content.ReadFromJsonAsync<Dictionary<string, object>>();

Assert.True(problem.ContainsKey("type"));
Assert.True(problem.ContainsKey("title"));
Assert.True(problem.ContainsKey("status"));
Assert.True(problem.ContainsKey("detail"));
Assert.True(problem.ContainsKey("errors"));
Assert.True(problem.ContainsKey("traceId"));
Assert.True(problem.ContainsKey("requestId"));
```

What this test proves:

- invalid requests return `application/problem+json`
- the payload contains the expected standard fields
- the custom `requestId` extension is present

### Invalid Body Example

Source: `test/DevHabit.IntegrationTests/Tests/HabitsController/CreateHabitsControllerTests.cs`

```csharp
Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);

ValidationProblemDetails? problem = await response.Content.ReadFromJsonAsync<ValidationProblemDetails>();

Assert.NotNull(problem);
Assert.Equal(StatusCodes.Status400BadRequest, problem.Status);
Assert.Equal("Bad Request", problem.Title);
Assert.Equal(2, problem.Errors.Count);
```

What this test proves:

- invalid input returns `400`
- the response includes field-level validation information

### Unit Test Example For Validator Rules

Source: `test/DevHabit.UnitTests/Dtos/Entries/CreateEntryDtoValidatorTests.cs`

```csharp
ValidationResult result = await _sut.ValidateAsync(dto);

Assert.False(result.IsValid);
ValidationFailure validationFailure = Assert.Single(result.Errors);
Assert.Equal(nameof(CreateEntryDto.HabitId), validationFailure.PropertyName);
```

What this test proves:

- the rule itself can be tested without running the whole API

Why it matters:

- validation can be verified quickly at the unit-test layer

## A Helpful Mental Model For Error Handling

When reading this project, think of invalid requests in three layers:

1. **Contract validation**
   DTO and query validators reject malformed input.
2. **Business validation**
   Controllers may still reject requests that reference missing related resources or violate domain rules.
3. **Unexpected failures**
   Global exception handling prevents the API from returning random or unsafe errors.

This mental model makes the code much easier to reason about.

## Common Mistakes

- Writing validation directly inside every controller action
- Returning plain strings like `"Invalid input"` instead of structured Problem Details
- Leaking raw exception details to the client
- Validating only JSON bodies and forgetting query parameters
- Mixing field-name conventions between C# and JSON

## Exercises

1. Open `CreateEntryDtoValidator` and list every rule that must pass before an entry can be created.
2. Trace the call flow for `EntriesController.CreateEntry` from `ValidateAndThrowAsync(...)` to the possible `Problem(...)` response when a habit is missing.
3. Open `ValidationExceptionHandler` and explain how `PropertyName` becomes camelCase in the final error payload.
4. Read `CrossCuttingTests.Api_ShouldReturnProblemDetails_WhenAnErrorOccurs` and list every field the test expects in the response.
5. Send an invalid request to `POST /api/habits` and compare the response with the handler and validator code.

## Summary

`DevHabit` handles invalid requests in a structured way:

- FluentValidation defines rules
- controllers trigger validation
- validation exceptions become `400 Bad Request` Problem Details responses
- unhandled exceptions become safe, generic Problem Details responses

This design has two big advantages:

- the controllers stay focused on business behavior
- clients get predictable error contracts

The next module builds on this by showing how read endpoints support searching, filtering, sorting, pagination, and data shaping.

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

# 07 - Authentication, Identity, JWT, and Refresh Tokens

## Goal

Understand how `DevHabit` authenticates users and keeps sessions usable across multiple requests by using:

- ASP.NET Core Identity
- JWT access tokens
- refresh tokens
- a separate user resource in the application domain

By the end of this module, you should be able to explain how a brand-new user goes from registration to authenticated API calls.

## Course Topics Covered

- Authentication in REST APIs
- Adding the users resource
- Introducing ASP.NET Core Identity
- Implementing user registration
- Token based authentication, JWT
- Supporting refresh tokens

Note:

- authorization details such as owner checks and role-based access are covered in the next batch

## Where This Appears In The Repository

The most useful files for this chapter are:

- `src/DevHabit.Api/DependencyInjection.cs`
- `src/DevHabit.Api/Controllers/AuthController.cs`
- `src/DevHabit.Api/Controllers/UsersController.cs`
- `src/DevHabit.Api/Database/ApplicationIdentityDbContext.cs`
- `src/DevHabit.Api/Entities/User.cs`
- `src/DevHabit.Api/Entities/RefreshToken.cs`
- `src/DevHabit.Api/Dtos/Auth/RegisterUserDto.cs`
- `src/DevHabit.Api/Dtos/Auth/RegisterUserDtoValidator.cs`
- `src/DevHabit.Api/Dtos/Auth/LoginUserDto.cs`
- `src/DevHabit.Api/Dtos/Auth/LoginUserDtoValidator.cs`
- `src/DevHabit.Api/Dtos/Auth/RefreshTokenDto.cs`
- `src/DevHabit.Api/Dtos/Auth/RefreshTokenDtoValidator.cs`
- `src/DevHabit.Api/Dtos/Auth/AccessTokensDto.cs`
- `src/DevHabit.Api/Dtos/Auth/TokenRequestDto.cs`
- `src/DevHabit.Api/Dtos/Users/UserMappings.cs`
- `src/DevHabit.Api/Services/TokenProvider.cs`
- `src/DevHabit.Api/Configurations/JwtAuthOptions.cs`
- `src/DevHabit.Api/Common/Auth/JwtCustomClaimNames.cs`
- `src/DevHabit.Api/Extensions/ClaimsPrincipalExtensions.cs`
- `src/DevHabit.Api/Requests/auth.http`
- `src/DevHabit.Api/Requests/users.http`
- `test/DevHabit.IntegrationTests/Tests/AuthController/RegisterAuthControllerTests.cs`
- `test/DevHabit.IntegrationTests/Tests/AuthController/LoginAuthControllerTests.cs`
- `test/DevHabit.IntegrationTests/Tests/AuthController/RefreshAuthControllerTests.cs`
- `test/DevHabit.IntegrationTests/Tests/UsersController/GetCurrentUsersControllerTests.cs`
- `test/DevHabit.UnitTests/Services/TokenProviderTests.cs`

## Authentication In A REST API

Authentication answers one question:

> Who is making this request?

In `DevHabit`, the answer is usually carried by a JWT access token sent in the `Authorization` header:

```http
Authorization: Bearer <access-token>
```

Simple analogy:

- registration creates your account
- login gives you a badge
- the badge is shown on future requests

## The Project Uses ASP.NET Core Identity

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddIdentity<IdentityUser, IdentityRole>()
    .AddEntityFrameworkStores<ApplicationIdentityDbContext>();
```

What this code does:

- enables ASP.NET Core Identity
- uses the `ApplicationIdentityDbContext` as the storage layer for users and roles

Why it matters:

- the project does not reinvent password hashing and identity storage from scratch
- Identity provides standard building blocks for user management

Course concept this teaches:

- mature frameworks often handle common security infrastructure better than ad-hoc custom code

## JWT Authentication Is Configured Explicitly

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.Configure<JwtAuthOptions>(builder.Configuration.GetSection("Jwt"));

builder.Services.AddAuthentication(options =>
{
    options.DefaultScheme = JwtBearerDefaults.AuthenticationScheme;
    options.DefaultAuthenticateScheme = JwtBearerDefaults.AuthenticationScheme;
    options.DefaultChallengeScheme = JwtBearerDefaults.AuthenticationScheme;
})
.AddJwtBearer(options =>
{
    options.MapInboundClaims = false;

    options.TokenValidationParameters = new()
    {
        ValidIssuer = jwtAuthOptions.Issuer,
        ValidAudience = jwtAuthOptions.Audience,
        IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtAuthOptions.Key)),
        ValidateIssuerSigningKey = true,
        NameClaimType = JwtRegisteredClaimNames.Email,
        RoleClaimType = JwtCustomClaimNames.Role,
    };
});
```

What this code does:

- configures the API to expect bearer tokens
- validates issuer, audience, and signing key
- tells the framework which claim should represent email and role

Why it matters:

- tokens are only useful if the server validates them correctly

Course concept this teaches:

- authentication is not just “issue token”; it is also “validate token on every protected request”

## JWT Configuration Lives In A Dedicated Options Class

Source: `src/DevHabit.Api/Configurations/JwtAuthOptions.cs`

```csharp
public sealed class JwtAuthOptions
{
    public required string Key { get; init; }
    public required string Issuer { get; init; }
    public required string Audience { get; init; }
    public int ExpirationInMinutes { get; init; }
    public int RefreshTokenExpirationInDays { get; init; }
}
```

What this code does:

- groups JWT settings into one strongly typed configuration object

Why it matters:

- token behavior becomes easier to configure and reason about

## The Project Has Two User Concepts

This is an important beginner point.

`DevHabit` uses:

1. `IdentityUser`
   This is the framework-managed authentication user.
2. `User`
   This is the application’s own domain user resource.

Source: `src/DevHabit.Api/Entities/User.cs`

```csharp
public sealed class User
{
    public required string Id { get; set; }
    public string? IdentityId { get; set; }
    public required string Email { get; set; }
    public required string Name { get; set; }
    public DateTime CreatedAtUtc { get; set; }
}
```

Source: `src/DevHabit.Api/Dtos/Users/UserMappings.cs`

```csharp
public static User ToEntity(this RegisterUserDto dto)
{
    return new()
    {
        Id = User.CreateNewId(),
        Name = dto.Name,
        Email = dto.Email,
        CreatedAtUtc = DateTime.UtcNow,
    };
}
```

What this means:

- Identity handles authentication concerns
- the domain `User` entity handles application-level user information

Why it matters:

- the API is separating framework identity concerns from domain modeling concerns

## The Users Resource Exists In The API

Source: `src/DevHabit.Api/Controllers/UsersController.cs`

```csharp
[Route("api/users")]
[Authorize(Roles = Roles.Member)]
[RequireUserId]
public sealed class UsersController(...) : ControllerBase
{
    [HttpGet("me")]
    public async Task<IActionResult> GetCurrentUser(
        AcceptHeaderDto acceptHeaderDto,
        CancellationToken cancellationToken)
    {
        ...
    }

    [HttpPut("me/profile")]
    public async Task<IActionResult> UpdateProfile(...)
    {
        ...
    }
}
```

What this code does:

- exposes a user resource for the currently authenticated person
- lets the client read or update user profile information

Why it matters:

- authentication is not only about tokens
- the API also models the current user as a resource

### Real Request Example

Source: `src/DevHabit.Api/Requests/users.http`

```http
### Get Current User
GET {{devHabitApiHostAddress}}/api/users/me
Authorization: Bearer {{token}}
Accept: application/json
```

### Real Test Example

Source: `test/DevHabit.IntegrationTests/Tests/UsersController/GetCurrentUsersControllerTests.cs`

```csharp
HttpResponseMessage response = await client.GetAsync(new Uri(EndpointRoute, UriKind.Relative));

Assert.Equal(HttpStatusCode.OK, response.StatusCode);
```

What this test proves:

- authenticated users can reach their own user resource

## Registration Creates Identity Data And Domain Data

Source: `src/DevHabit.Api/Controllers/AuthController.cs`

```csharp
[HttpPost("register")]
public async Task<IActionResult> Register(
    RegisterUserDto registerUserDto,
    IValidator<RegisterUserDto> validator,
    DevHabitMetrics devHabitMetrics,
    CancellationToken cancellationToken)
{
    await validator.ValidateAndThrowAsync(registerUserDto, cancellationToken);

    bool emailIsTaken = await _userManager.FindByEmailAsync(registerUserDto.Email) is not null;
    bool usernameIsTaken = await _userManager.FindByNameAsync(registerUserDto.Name) is not null;

    using IDbContextTransaction transaction = await _identityDbContext.Database.BeginTransactionAsync(cancellationToken);

    IdentityUser identityUser = new()
    {
        UserName = registerUserDto.Name,
        Email = registerUserDto.Email,
    };

    IdentityResult createUserResult = await _userManager.CreateAsync(identityUser, registerUserDto.Password);
    await _userManager.AddToRoleAsync(identityUser, Roles.Member);

    User user = registerUserDto.ToEntity();
    user.IdentityId = identityUser.Id;

    _appDbContext.Users.Add(user);
    await _appDbContext.SaveChangesAsync(cancellationToken);
    ...
}
```

What this code does:

- validates the registration DTO
- checks for duplicate email and username
- creates the Identity user
- assigns the `Member` role
- creates the application-domain user
- links the domain user to the Identity user

Why it matters:

- registration is doing more than inserting one row
- it is coordinating two related persistence models

Course concept this teaches:

- authentication systems often involve both framework-managed identity data and application-specific user data

## The Registration DTO Has Its Own Validation Rules

Source: `src/DevHabit.Api/Dtos/Auth/RegisterUserDtoValidator.cs`

```csharp
public sealed class RegisterUserDtoValidator : AbstractValidator<RegisterUserDto>
{
    public RegisterUserDtoValidator()
    {
        RuleFor(x => x.Name)
            .NotEmpty()
            .WithMessage("Name must not be empty");

        RuleFor(x => x.Email)
            .NotEmpty()
            .EmailAddress()
            .WithMessage("Must be a valid email address");

        RuleFor(x => x.ConfirmationPassword)
            .Equal(x => x.Password)
            .WithMessage("Passwords do not match");
    }
}
```

What this code does:

- ensures the request shape is valid before registration logic runs

### Real Registration Request

Source: `src/DevHabit.Api/Requests/auth.http`

```http
### Register a User
POST {{devHabitApiHostAddress}}/api/auth/register
Accept: application/json
Content-Type: application/json

{
  "name": "TestUser",
  "email": "test@mail.com",
  "password": "Az123456!",
  "confirmationPassword": "Az123456!"
}
```

### Real Registration Test

Source: `test/DevHabit.IntegrationTests/Tests/AuthController/RegisterAuthControllerTests.cs`

```csharp
HttpResponseMessage response = await client.PostAsJsonAsync(EndpointRoute, dto);

Assert.Equal(HttpStatusCode.OK, response.StatusCode);

AccessTokensDto? accessTokensDto = await response.Content.ReadFromJsonAsync<AccessTokensDto>();
Assert.NotNull(accessTokensDto);
Assert.NotEmpty(accessTokensDto.AccessToken);
Assert.NotEmpty(accessTokensDto.RefreshToken);
```

What this test proves:

- successful registration returns tokens immediately

## Login Verifies Credentials And Issues New Tokens

Source: `src/DevHabit.Api/Controllers/AuthController.cs`

```csharp
[HttpPost("login")]
public async Task<IActionResult> Login(
    LoginUserDto loginUserDto,
    IValidator<LoginUserDto> validator,
    CancellationToken cancellationToken)
{
    await validator.ValidateAndThrowAsync(loginUserDto, cancellationToken);

    IdentityUser? identityUser = await _userManager.FindByEmailAsync(loginUserDto.Email);

    if (identityUser is null || !await _userManager.CheckPasswordAsync(identityUser, loginUserDto.Password))
    {
        return Unauthorized();
    }

    IList<string> roles = await _userManager.GetRolesAsync(identityUser);

    TokenRequestDto tokenRequest = new()
    {
        UserId = identityUser.Id,
        Email = identityUser.Email!,
        Roles = [.. roles],
    };

    AccessTokensDto accessTokens = _tokenProvider.Create(tokenRequest);
    ...
    return Ok(accessTokens);
}
```

What this code does:

- validates the login DTO
- finds the identity user by email
- checks the password
- loads roles
- generates a new access token and refresh token

Why it matters:

- login does not “create a session on the server”
- instead, it returns credentials the client can send on future requests

### Real Login Request

Source: `src/DevHabit.Api/Requests/auth.http`

```http
### Login a User
POST {{devHabitApiHostAddress}}/api/auth/login
Accept: application/json
Content-Type: application/json

{
  "email": "test@mail.com",
  "password": "Az123456!"
}
```

### Real Login Test

Source: `test/DevHabit.IntegrationTests/Tests/AuthController/LoginAuthControllerTests.cs`

```csharp
HttpResponseMessage response = await client.PostAsJsonAsync(EndpointRoute, dto);

Assert.Equal(HttpStatusCode.OK, response.StatusCode);

AccessTokensDto? tokens = await response.Content.ReadFromJsonAsync<AccessTokensDto>();
Assert.NotEmpty(tokens.AccessToken);
Assert.NotEmpty(tokens.RefreshToken);
```

## Token Generation Happens In A Dedicated Service

Source: `src/DevHabit.Api/Services/TokenProvider.cs`

```csharp
public AccessTokensDto Create(TokenRequestDto tokenRequest)
{
    return new(GenerateToken(tokenRequest), GenerateRefreshToken());
}
```

Source: `src/DevHabit.Api/Dtos/Auth/TokenRequestDto.cs`

```csharp
public sealed record TokenRequestDto
{
    public required string UserId { get; init; }
    public required string Email { get; init; }
    public required IEnumerable<string> Roles { get; init; }
}
```

What this code does:

- takes the identity ID, email, and roles
- returns both token types in one response object

Why it matters:

- controllers do not need to know the low-level details of token creation

## What The JWT Access Token Contains

Source: `src/DevHabit.Api/Services/TokenProvider.cs`

```csharp
List<Claim> claims =
[
    new(JwtRegisteredClaimNames.Sub, tokenRequest.UserId),
    new(JwtRegisteredClaimNames.Email, tokenRequest.Email),
    .. tokenRequest.Roles.Select(role => new Claim(JwtCustomClaimNames.Role, role)),
];
```

Source: `src/DevHabit.Api/Common/Auth/JwtCustomClaimNames.cs`

```csharp
public const string Role = "role";
```

What this code does:

- stores the identity user ID in the `sub` claim
- stores the email in the `email` claim
- stores each role using the custom `role` claim name

Why it matters:

- later requests can identify the caller without re-sending email and password

## The Access Token Is Signed And Expiring

Source: `src/DevHabit.Api/Services/TokenProvider.cs`

```csharp
SecurityTokenDescriptor tokenDescriptor = new()
{
    Issuer = _jwtAuthOptions.Issuer,
    Audience = _jwtAuthOptions.Audience,
    Subject = new ClaimsIdentity(claims),
    SigningCredentials = signingCredentials,
    Expires = DateTime.UtcNow.AddMinutes(_jwtAuthOptions.ExpirationInMinutes),
};
```

What this code does:

- signs the token
- limits its lifetime

Why it matters:

- short-lived access tokens are safer than long-lived ones

### Real Unit Test Evidence

Source: `test/DevHabit.UnitTests/Services/TokenProviderTests.cs`

```csharp
ClaimsPrincipal claimsPrincipal = handler.ValidateToken(
    accessTokensDto.AccessToken,
    validationParameters,
    out SecurityToken validatedToken);

Assert.Equal(dto.UserId, claimsPrincipal.FindFirstValue(JwtRegisteredClaimNames.Sub));
Assert.Equal(dto.Email, claimsPrincipal.FindFirstValue(JwtRegisteredClaimNames.Email));
Assert.Contains(claimsPrincipal.FindAll(JwtCustomClaimNames.Role), claim => claim.Value == Roles.Member);
```

What this test proves:

- the generated JWT is valid
- the expected claims are really present

## Refresh Tokens Extend The Session Without Re-Sending Passwords

The access token is short-lived.  
The refresh token lets the client request a new access token later.

Source: `src/DevHabit.Api/Entities/RefreshToken.cs`

```csharp
public sealed class RefreshToken
{
    public Guid Id { get; set; }
    public required string UserId { get; set; }
    public required string Token { get; set; }
    public DateTime ExpiresAtUtc { get; set; }
    public IdentityUser User { get; set; } = null!;
}
```

What this code does:

- stores refresh tokens in persistence instead of treating them as throwaway strings

Why it matters:

- the server can validate whether the refresh token still exists and is still valid

## Refresh Token Generation

Source: `src/DevHabit.Api/Services/TokenProvider.cs`

```csharp
private static string GenerateRefreshToken()
{
    byte[] guidBytes = Encoding.UTF8.GetBytes(Guid.CreateVersion7().ToString());
    byte[] randomBytes = RandomNumberGenerator.GetBytes(32);
    return Convert.ToBase64String([.. guidBytes, .. randomBytes]);
}
```

What this code does:

- creates a high-entropy, base64-encoded token

Why it matters:

- refresh tokens should be hard to guess

### Unit Test Evidence

Source: `test/DevHabit.UnitTests/Services/TokenProviderTests.cs`

```csharp
AccessTokensDto accessTokensDto1 = _sut.Create(dto);
AccessTokensDto accessTokensDto2 = _sut.Create(dto);

Assert.NotEqual(accessTokensDto1.RefreshToken, accessTokensDto2.RefreshToken);
```

What this test proves:

- refresh tokens are unique between calls

## Refresh Endpoint

Source: `src/DevHabit.Api/Controllers/AuthController.cs`

```csharp
[HttpPost("refresh")]
public async Task<IActionResult> Refresh(
    RefreshTokenDto refreshTokenDto,
    IValidator<RefreshTokenDto> validator,
    CancellationToken cancellationToken)
{
    await validator.ValidateAndThrowAsync(refreshTokenDto, cancellationToken);

    RefreshToken? refreshToken = await _identityDbContext.RefreshTokens
        .Include(x => x.User)
        .FirstOrDefaultAsync(x => x.Token == refreshTokenDto.RefreshToken, cancellationToken);

    if (refreshToken is null || refreshToken.ExpiresAtUtc < DateTime.UtcNow)
    {
        return Unauthorized();
    }

    IList<string> roles = await _userManager.GetRolesAsync(refreshToken.User);

    TokenRequestDto tokenRequest = new()
    {
        UserId = refreshToken.UserId,
        Email = refreshToken.User.Email!,
        Roles = [.. roles],
    };

    AccessTokensDto accessTokens = _tokenProvider.Create(tokenRequest);

    refreshToken.Token = accessTokens.RefreshToken;
    refreshToken.ExpiresAtUtc = DateTime.UtcNow.AddMinutes(_jwtAuthOptions.RefreshTokenExpirationInDays);

    await _identityDbContext.SaveChangesAsync(cancellationToken);

    return Ok(accessTokens);
}
```

What this code does:

- validates the submitted refresh token
- looks it up in the database
- rejects missing or expired tokens
- generates new access and refresh tokens
- rotates the stored refresh token value

Why it matters:

- the client can stay authenticated without logging in again immediately

Important note:

- the code currently updates `ExpiresAtUtc` with `AddMinutes(_jwtAuthOptions.RefreshTokenExpirationInDays)`
- based on the property name, this looks like it was probably intended to use days instead of minutes
- the chapter should describe the code as it exists and avoid silently “fixing” that detail in the explanation

### Real Refresh Request

Source: `src/DevHabit.Api/Requests/auth.http`

```http
### Refresh a User Tokens
POST {{devHabitApiHostAddress}}/api/auth/refresh
Accept: application/json
Content-Type: application/json

{
  "refreshToken": ""
}
```

### Real Refresh Test

Source: `test/DevHabit.IntegrationTests/Tests/AuthController/RefreshAuthControllerTests.cs`

```csharp
RefreshTokenDto dto = new(initialTokens.RefreshToken);

HttpResponseMessage response = await client.PostAsJsonAsync(EndpointRoute, dto);

Assert.Equal(HttpStatusCode.OK, response.StatusCode);
```

What this test proves:

- valid refresh tokens can be exchanged for new credentials

## Protected Endpoints Expect Authentication

Source: `test/DevHabit.IntegrationTests/Tests/CrossCuttingTests.cs`

```csharp
HttpResponseMessage response = await client.GetAsync(new Uri(endpoint, UriKind.Relative));

Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
Assert.Equal("Bearer", response.Headers.WwwAuthenticate.First().Scheme);
```

What this test proves:

- protected endpoints reject unauthenticated requests
- the API clearly signals that it expects bearer authentication

## From JWT Claims To Current User Context

Source: `src/DevHabit.Api/Extensions/ClaimsPrincipalExtensions.cs`

```csharp
public static string? GetIdentityId(this ClaimsPrincipal? claimsPrincipal)
{
    string? identityId = claimsPrincipal?.FindFirstValue(JwtRegisteredClaimNames.Sub);
    return identityId;
}
```

What this code does:

- reads the identity user ID back from the JWT `sub` claim

Why it matters:

- later modules will build on this to explain owner-based authorization and domain-user resolution

## Common Mistakes

- Thinking JWT authentication means the server stops validating anything
- Forgetting that registration creates both identity data and domain user data
- Treating refresh tokens as if they were the same as access tokens
- Sending email and password on every request instead of using bearer tokens
- Mixing up authentication questions (“who are you?”) with authorization questions (“what are you allowed to do?”)

## Exercises

1. Trace the registration flow from `RegisterUserDto` to `IdentityUser` and then to the domain `User` entity.
2. Open `TokenProvider.Create(...)` and list every claim added to the JWT.
3. Read `LoginAuthControllerTests` and identify which assertions prove that login returns both token types.
4. Read `RefreshAuthControllerTests` and explain how the refresh endpoint differs from login.
5. Register a user, log in, call `GET /api/users/me`, and then try the same request without the bearer token.

## Summary

`DevHabit` handles authentication through a layered flow:

- ASP.NET Core Identity stores authentication users and roles
- the API also stores a domain-level `User` resource
- registration creates both kinds of user data
- login issues JWT access tokens and refresh tokens
- refresh tokens let the client obtain new credentials later
- protected endpoints require the bearer token on future requests

The next module will build on this foundation by focusing on authorization: ownership checks, roles, and access control rules.
