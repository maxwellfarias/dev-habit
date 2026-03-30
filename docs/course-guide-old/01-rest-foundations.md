# 01 - REST Foundations

## Goal

Understand what REST is, how this project applies REST ideas, and how to study this codebase as a practical replacement for watching the full course.

## Concepts Covered

- Agenda, course structure, and how to use this guide
- REST introduction
- Richardson Maturity Model
- API-First mindset
- What we build in DevHabit
- High-level project setup context

## Code Walkthrough

### 1) Resource-oriented endpoints

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
[ApiController] // Tells ASP.NET this class exposes HTTP API endpoints
[Route("api/habits")] // Resource collection path
[Authorize(Roles = Roles.Member)] // Protected API resource
[RequireUserId] // Maps identity user -> domain user id
[ApiVersion(1.0)] // Versioned API behavior
public sealed class HabitsController(...) : ControllerBase
{
    [HttpGet] // GET /api/habits
    public async Task<IActionResult> GetHabits(...) { ... }

    [HttpPost] // POST /api/habits
    public async Task<ActionResult<HabitDto>> CreateHabit(...) { ... }
}
```

Why it matters:

- REST is resource-first. Here, `habits` is a resource.
- HTTP method describes the action (`GET`, `POST`), not the URL name.

### 2) API behavior starts in `Program.cs`

Source: `src/DevHabit.Api/Program.cs`

```csharp
var builder = WebApplication.CreateBuilder(args);

builder.AddApiServices();
builder.AddErrorHandling();
builder.AddDatabase();
builder.AddAuthenticationServices();

var app = builder.Build();

app.UseAuthentication();
app.UseAuthorization();
app.MapControllers(); // Enables attribute-routed REST endpoints
```

Why it matters:

- This is the API startup pipeline.
- Every REST capability (validation, security, docs, etc.) is registered here.

### 3) Richardson Maturity Model signals in this project

Source: `src/DevHabit.Api/Common/Hateoas/LinkRelations.cs`

```csharp
internal static class LinkRelations
{
    public const string Self = "self";
    public const string Create = "create";
    public const string Update = "update";
    public const string Delete = "delete";
    public const string NextPage = "next-page";
}
```

Why it matters:

- Level 2: this API clearly uses resources + HTTP verbs + status codes.
- Level 3: HATEOAS links exist (`self`, `next-page`, etc.), guiding clients.

## REST Introduction (Practical View)

REST is a set of constraints for building network APIs where:

- Resources are identified by URLs (`/api/habits`, `/api/entries`).
- Standard HTTP methods define behavior.
- Representations are exchanged (JSON in this project).
- Stateless requests are preferred.

In DevHabit, each request includes everything needed (auth token, query filters, body payload). The server does not rely on sticky session memory for API state.

## API-First in This Repository

API-first means we design API contracts deliberately before client-specific shortcuts.

Examples in this project:

- DTO-based contracts (`Dtos/*`).
- Version-aware media types.
- OpenAPI generation for external consumers.
- Consistent response codes and Problem Details errors.

## What We Build (Project Vision)

DevHabit is a versioned REST API for tracking habits and entries with:

- User registration/login
- JWT auth + refresh tokens
- Resource CRUD and child resources
- Search, sorting, pagination, data shaping
- HATEOAS
- API versioning
- GitHub integration
- Background jobs
- Testing at multiple layers

## Simple Analogy

Think of REST like a library:

- URLs are shelves (`/api/habits`)
- HTTP verbs are actions (`GET` read, `POST` add)
- Status codes are librarian responses (`200 OK`, `404 Not Found`)
- HATEOAS links are signboards pointing to related shelves/actions

## Common Pitfalls

- Treating REST URLs like action verbs (`/doCreateHabit`) instead of resources.
- Ignoring status codes and always returning `200`.
- Mixing domain entities directly into API contracts.
- Building endpoints without clear version/change strategy.

## Quick Exercise

1. Open `HabitsController`, `TagsController`, and `EntriesController`.
2. List each controller's base route and HTTP methods.
3. Classify each endpoint as collection-level or item-level resource operation.

