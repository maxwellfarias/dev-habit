# 15 - Course Gap Matrix and Next Steps

## Goal

Provide a full syllabus-to-repository mapping so you can see exactly what is implemented, partially implemented, or conceptual-only in this codebase snapshot.

## Concepts Covered

- Full syllabus coverage audit
- Implemented vs partially implemented vs conceptual-only classification
- Practical next-step planning for missing topics

Snapshot reference: **March 29, 2026**

Status legend:

- **Implemented**: topic is present in code and test flows.
- **Partially Implemented**: core concept exists, but not the full course variation.
- **Conceptual Only**: not implemented in repository code.

## Code Walkthrough (Evidence Style)

The matrix classifications come from concrete repository evidence like these examples:

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
[HttpPost]
[IdempotentRequest] // Evidence for "Idempotence and REST APIs"
public async Task<ActionResult<EntryDto>> CreateEntry(...) { ... }

[HttpGet("cursor")] // Evidence for "Cursor Pagination"
public async Task<IActionResult> GetEntriesCursor(...) { ... }
```

Source: `src/DevHabit.Api/Program.cs`

```csharp
app.UseSwagger();         // Evidence for OpenAPI/Swagger support
app.MapScalarApiReference(); // Evidence for Scalar UI support
```

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddAuthentication(...).AddJwtBearer(...); // Auth/JWT evidence
builder.Services.AddRateLimiter(...);                      // Rate limiting evidence
```

## Syllabus Coverage Matrix

### Introduction

| Topic | Status | Evidence / Notes |
|---|---|---|
| Agenda, Your Instructor, Course Structure | Conceptual Only | Course framing topic, not code. |
| How To Use This Course | Conceptual Only | Replaced by this documentation path. |

### REST Introduction

| Topic | Status | Evidence / Notes |
|---|---|---|
| Introduction | Conceptual Only | Chapter framing topic. |
| Introducing REST | Implemented | Resource-based controllers in `src/DevHabit.Api/Controllers`. |
| Richardson Maturity Model | Partially Implemented | Strong level 2 + HATEOAS links for level 3 behavior. |
| API-First | Partially Implemented | DTO contracts + OpenAPI + versioning, but no formal design-first artifacts in repo. |
| What We Will Build | Implemented | Habit tracking REST API with auth/integrations/jobs/tests. |
| Project Setup | Implemented | `README.md`, `Program.cs`, Docker compose files, config files. |

### Building REST APIs

| Topic | Status | Evidence / Notes |
|---|---|---|
| Introduction | Conceptual Only | Chapter framing topic. |
| HTTP Methods | Implemented | CRUD endpoints across habits/tags/entries/users/github/imports. |
| HTTP Status Codes | Implemented | 200/201/204/400/401/403/404/409/412/429 in controllers/middleware. |
| Designing REST APIs - Best Practices | Partially Implemented | Strong route/resource patterns, but no standalone design spec files. |
| Introducing the Database, EF Core | Implemented | `ApplicationDbContext`, configs, migrations, Npgsql integration. |
| Getting Resources - GET | Implemented | Collection/item reads in all main controllers. |
| Creating Resources - POST | Implemented | Create endpoints in habits/tags/entries/import jobs/auth actions. |
| Updating Resources - PUT | Implemented | Update endpoints and relationship upsert endpoints. |
| Partially Updating Resources - PATCH | Implemented | `HabitsController.PatchHabit` using JSON Patch. |
| Deleting Resources - DELETE | Implemented | Delete endpoints in habits/tags/entries/habit-tags/github token revoke. |
| Adding Another Resource | Implemented | Multiple resources: habits, tags, entries, users, github, imports. |
| Working With Child Resources | Implemented | `/api/habits/{habitId}/tags`. |
| REST API Validation, Problem Details | Implemented | FluentValidation + ProblemDetails + custom handlers. |
| Exception Handling | Implemented | `ValidationExceptionHandler`, `GlobalExceptionHandler`. |
| Supporting Searching and Filtering | Implemented | Query filters on habits/tags/entries. |
| Supporting Sorting | Implemented | Dynamic sort mapping in `QueryableExtensions`. |
| Implementing Pagination | Implemented | Page/page_size + pagination metadata. |
| Supporting Data Shaping | Implemented | `fields` support through `DataShaper`. |

### HATEOAS and Change Management

| Topic | Status | Evidence / Notes |
|---|---|---|
| Introduction | Conceptual Only | Chapter framing topic. |
| Hypermedia As The Engine Of Application State | Implemented | Link generation + media-type gated inclusion. |
| Quick Code Refactoring | Partially Implemented | HATEOAS logic centralized in extensions/services. |
| Implementing HATEOAS | Implemented | `LinkService`, `HateoasExtensions`, link relations. |
| Content Negotiation | Implemented | Accept-header driven responses and 406 behavior. |
| API Versioning | Implemented | Asp.Versioning setup + versioned media types. |
| Implementing API Versioning | Implemented | Habits v1/v2 endpoint variations and doc grouping. |
| API Change Management | Partially Implemented | Versioned responses exist; formal deprecation lifecycle policy is not explicit in repo. |

### Authentication and Authorization

| Topic | Status | Evidence / Notes |
|---|---|---|
| Introduction | Conceptual Only | Chapter framing topic. |
| Authentication in REST APIs | Implemented | JWT bearer setup + auth endpoints. |
| Adding the Users Resource | Implemented | `UsersController` with profile and admin path. |
| Introducing ASP.NET Core Identity | Implemented | Identity context, role store, user manager usage. |
| Implementing User Registration | Implemented | `POST /api/auth/register`. |
| Token Based Authentication, JWT | Implemented | `TokenProvider`, JWT validation config. |
| Supporting Refresh Tokens | Implemented | Refresh token persistence and refresh endpoint. |
| Protecting Resources: Owner Authorization | Implemented | `RequireUserId` + per-user filtering. |
| Role-Based Authorization | Implemented | `Roles.Admin` / `Roles.Member` endpoint guards. |
| Advanced Authorization - RBAC, ABAC | Partially Implemented | RBAC yes, dedicated ABAC policy handlers not present. |
| Integrating With External APIs | Implemented | GitHub API integration (Refit + services + controller). |
| Protecting Sensitive Data With Encryption | Implemented | AES encryption for stored GitHub tokens. |

### Client (UI) Integration With REST APIs

| Topic | Status | Evidence / Notes |
|---|---|---|
| Introduction | Conceptual Only | Chapter framing topic. |
| Introducing the React Client Application | Conceptual Only | No React client project in `src`. |
| Adding the Entries Resource, GitHub Integration | Partially Implemented | API side implemented; UI side not present. |
| Batch Resource Creation | Implemented | `POST /api/entries/batch`. |
| HATEOAS: Driving Client Behavior | Partially Implemented | API provides links; no UI consumer implementation in repo. |
| OpenAPI and HTTP Client Generation | Partially Implemented | OpenAPI + Refit in server; generated client SDK workflow not present. |

### Advanced REST API Concerns

| Topic | Status | Evidence / Notes |
|---|---|---|
| Introduction | Conceptual Only | Chapter framing topic. |
| HTTP Caching | Implemented | Response cache + ETag middleware behavior. |
| Optimistic Locking, Concurrency Control | Implemented | `If-Match` + `412 Precondition Failed`. |
| Cursor Pagination | Implemented | `/api/entries/cursor` with encoded cursor. |
| Refit - Automatic HTTP Client Generation | Implemented | `IGitHubApi` interface client registration. |
| HTTP Resilience, Polly | Implemented | `AddStandardResilienceHandler`. |
| Rate Limiting and REST APIs | Implemented | Partitioned rate limiting policy + `429` response details. |
| Idempotence and REST APIs | Implemented | `IdempotentRequestAttribute` + `Idempotency-Key`. |
| Webhooks | Conceptual Only | No webhook controller/signature workflow in repository. |
| Building Asynchronous REST APIs | Implemented | Entry import job resource + background processing. |

### Testing REST APIs

| Topic | Status | Evidence / Notes |
|---|---|---|
| Introduction | Conceptual Only | Chapter framing topic. |
| Unit Testing and REST APIs | Implemented | Unit test project for validators/services/data shaping. |
| Unit Testing: The Complete Picture | Implemented | Coverage of token, encryption, validators, shaping components. |
| Integration Testing REST APIs | Implemented | Integration test project with real HTTP and DB container. |
| Testing External Services Using WireMock | Implemented | `GitHubApiServer` in integration/functional tests. |
| Integration Testing: The Complete Picture | Implemented | Auth, ownership, filters, errors, and controllers covered. |
| Functional Testing - Creating End-to-End Tests | Implemented | Full flow tests in functional test project. |
| Automated Testing in CI/CD Pipelines | Implemented | Pipeline workflow runs restore/build/test before deploy. |

### Documenting REST APIs

| Topic | Status | Evidence / Notes |
|---|---|---|
| Introduction | Conceptual Only | Chapter framing topic. |
| OpenAPI Support in .NET | Implemented | Swagger + API explorer + endpoint metadata. |
| Introducing Swagger for Documenting APIs | Implemented | Swagger middleware and config options. |
| Adding Rich REST API Documentation | Implemented | Endpoint summaries/descriptions + XML comments inclusion. |
| Documenting Multiple API Versions | Implemented | Version-grouped Swagger/Scalar documents. |
| Documenting Authentication | Implemented | Bearer scheme and security requirement in Swagger config. |
| Exploring OpenAPI UI Alternatives - Scalar | Implemented | Scalar configured and exposed in `Program.cs`. |

## Priority Next Steps (Recommended)

1. Implement a React client (`src/DevHabit.Web`) that consumes OpenAPI contract and HATEOAS links.
2. Add webhook endpoint(s) with signature validation and replay protection.
3. Introduce explicit ABAC policies via `IAuthorizationHandler` requirements.
4. Add formal API change-management docs (deprecation/version sunset policy).
5. Move in-memory idempotency/etag stores to distributed storage for multi-instance production.

## Simple Analogy

This matrix is like a road trip checklist:

- Green items are already packed (implemented).
- Yellow items are partially packed (partial).
- Red items still need preparation (conceptual only).

## Common Pitfalls

- Treating "partially implemented" as "done."
- Ignoring conceptual-only topics when planning production readiness.
- Adding new features without updating the coverage matrix.

## Quick Exercise

1. Pick one conceptual-only topic (for example Webhooks).
2. Write a mini implementation plan with:
   - endpoint route
   - security requirements
   - test strategy
3. Map which existing modules in this guide will help you implement it fastest.
