# 12 - Course Coverage Gap Matrix and Next Steps

## Purpose

This chapter maps the full syllabus to current repository implementation.

Status legend:
- `Implemented`: topic is present in code/tests.
- `Partially Implemented`: core idea exists but not full expected scope.
- `Not Implemented`: topic absent in this repository.

Snapshot date:
- March 29, 2026

## Coverage Matrix

### Introduction

| Topic | Status | Evidence / Notes |
|---|---|---|
| Agenda, Your Instructor, Course Structure | Partially Implemented | Covered in this guide chapter `00`; not a code feature. |
| How To Use This Course | Implemented | This guide `README.md` + chapter sequencing. |

### REST Introduction

| Topic | Status | Evidence / Notes |
|---|---|---|
| Introduction | Implemented | Guide chapter `01`. |
| Introducing REST | Implemented | Resource controllers in `src/DevHabit.Api/Controllers`. |
| Richardson Maturity Model | Partially Implemented | Strong level 2; HATEOAS links for level 3 behavior. |
| API-First | Partially Implemented | DTO contracts + OpenAPI + versioning; no separate design-first repo/spec workflow. |
| What We Will Build | Implemented | Habit API with auth, jobs, integration, tests. |
| Project Setup | Implemented | `README.md`, `Program.cs`, `DependencyInjection.cs`, docker files. |

### Building REST APIs

| Topic | Status | Evidence / Notes |
|---|---|---|
| Introduction | Implemented | Chapters `02` and `03`. |
| HTTP Methods | Implemented | CRUD endpoints across controllers. |
| HTTP Status Codes | Implemented | 200/201/204/400/401/403/404/409/412/429 flows. |
| Designing REST APIs - Best Practices | Implemented | Resource routes, child resources, versioning, validation patterns. |
| Introducing the Database, EF Core | Implemented | `ApplicationDbContext`, configurations, migrations. |
| Getting Resources - GET | Implemented | `GET` collection/item in habits/tags/entries/users/import jobs. |
| Creating Resources - POST | Implemented | Habits, tags, entries, imports, auth register/login/refresh. |
| Updating Resources - PUT | Implemented | Habits, tags, entries, habit-tags upsert, profile update. |
| Partially Updating Resources - PATCH | Implemented | `PATCH /api/habits/{id}` with JSON Patch. |
| Deleting Resources - DELETE | Implemented | Habits, tags, entries, habit-tags, GitHub token revoke. |
| Adding Another Resource | Implemented | Tags, entries, users, github, imports resources. |
| Working With Child Resources | Implemented | `/api/habits/{habitId}/tags`. |
| REST API Validation, Problem Details | Implemented | FluentValidation + ProblemDetails + middleware handlers. |
| Exception Handling | Implemented | `ValidationExceptionHandler`, `GlobalExceptionHandler`. |
| Supporting Searching and Filtering | Implemented | Query pipelines in habits/tags/entries controllers. |
| Supporting Sorting | Implemented | `SortByQueryString` + mappings. |
| Implementing Pagination | Implemented | offset pagination with `page`/`page_size`. |
| Supporting Data Shaping | Implemented | `DataShaper` + `fields` query param. |

### HATEOAS and Change Management

| Topic | Status | Evidence / Notes |
|---|---|---|
| Introduction | Implemented | Chapter `05`. |
| Hypermedia As The Engine Of Application State | Implemented | Link relation system + conditional inclusion by media type. |
| Quick Code Refactoring | Partially Implemented | Some abstractions (`HateoasExtensions`, `LinkService`), no dedicated refactor module. |
| Implementing HATEOAS | Implemented | `WithHateoasAsync` + links in controllers. |
| Content Negotiation | Implemented | `Accept`-based representation + `ReturnHttpNotAcceptable`. |
| API Versioning | Implemented | Asp.Versioning + media type reader configuration. |
| Implementing API Versioning | Implemented | Habits v1/v2 response shape support. |
| API Change Management | Partially Implemented | Version coexistence present; no formal deprecation lifecycle policy docs. |

### Authentication and Authorization

| Topic | Status | Evidence / Notes |
|---|---|---|
| Introduction | Implemented | Chapter `06`. |
| Authentication in REST APIs | Implemented | JWT bearer auth pipeline. |
| Adding the Users Resource | Implemented | `UsersController`. |
| Introducing ASP.NET Core Identity | Implemented | Identity context + user manager usage. |
| Implementing User Registration | Implemented | `/api/auth/register`. |
| Token Based Authentication, JWT | Implemented | `TokenProvider` + JWT validation config. |
| Supporting Refresh Tokens | Implemented | `RefreshToken` entity + `/api/auth/refresh`. |
| Protecting Resources: Owner Authorization | Implemented | `RequireUserId` + ownership filters. |
| Role-Based Authorization | Implemented | `[Authorize(Roles = ...)]`. |
| Advanced Authorization - RBAC, ABAC | Partially Implemented | RBAC implemented; ABAC/policy handlers not yet implemented. |
| Integrating With External APIs | Implemented | GitHub services + Refit/HttpClient + tests. |
| Protecting Sensitive Data With Encryption | Implemented | `EncryptionService` + encrypted token storage. |

### Client (UI) Integration

| Topic | Status | Evidence / Notes |
|---|---|---|
| Introduction | Implemented | Chapter `07`. |
| Introducing the React Client Application | Not Implemented | No React app in repository. Blueprint provided in chapter `07`. |
| Adding the Entries Resource, GitHub Integration | Implemented | `EntriesController`, `GitHubController`, related jobs/services. |
| Batch Resource Creation | Implemented | `POST /api/entries/batch`. |
| HATEOAS: Driving Client Behavior | Partially Implemented | API emits links; no frontend in repo to consume links dynamically. |
| OpenAPI and HTTP Client Generation | Partially Implemented | OpenAPI docs present; Refit used for GitHub client; no generated API client for DevHabit itself yet. |

### Advanced REST API Concerns

| Topic | Status | Evidence / Notes |
|---|---|---|
| Introduction | Implemented | Chapter `08`. |
| HTTP Caching | Implemented | `[ResponseCache]` + ETag middleware behavior. |
| Optimistic Locking, Concurrency Control | Partially Implemented | `If-Match` + `412`; ETag store is in-memory only. |
| Cursor Pagination | Implemented | `GET /api/entries/cursor` + cursor DTO. |
| Refit - Automatic HTTP Client Generation | Implemented | Refit interface for GitHub API. |
| HTTP Resilience, Polly | Implemented | `.AddStandardResilienceHandler()` from .NET resilience stack. |
| Rate Limiting and REST APIs | Implemented | global rate limiter + endpoint-level usage. |
| Idempotence and REST APIs | Implemented | `IdempotentRequestAttribute` with `Idempotency-Key`. |
| Webhooks | Not Implemented | No webhook resource; blueprint in chapter `08`. |
| Building Asynchronous REST APIs | Implemented | import-job resource pattern + polling status. |

### Testing REST APIs

| Topic | Status | Evidence / Notes |
|---|---|---|
| Introduction | Implemented | Chapter `10`. |
| Unit Testing and REST APIs | Implemented | unit tests under `test/DevHabit.UnitTests`. |
| Unit Testing: The Complete Picture | Partially Implemented | Strong service/validation coverage; can expand domain edge-case coverage. |
| Integration Testing REST APIs | Implemented | integration suite with app host + DB container. |
| Testing External Services Using WireMock | Implemented | `GitHubApiServer` in integration/functional tests. |
| Integration Testing: The Complete Picture | Implemented | cross-cutting + controller-specific integration tests. |
| Functional Testing - Creating End-to-End Tests | Implemented | flow tests under `test/DevHabit.FunctionalTests/Tests`. |
| Automated Testing in CI/CD Pipelines | Implemented | `.github/workflows/pipeline.yml` build/test stages. |

### Documenting REST APIs

| Topic | Status | Evidence / Notes |
|---|---|---|
| Introduction | Implemented | Chapter `11`. |
| OpenAPI Support in .NET | Implemented | Swagger generation and API explorer configuration. |
| Introducing Swagger for Documenting APIs | Implemented | `UseSwagger`, `UseSwaggerUI`. |
| Adding Rich REST API Documentation | Implemented | endpoint summary/description metadata + XML comments inclusion. |
| Documenting Multiple API Versions | Implemented | version groups in Swagger and Scalar configuration. |
| Documenting Authentication | Implemented | JWT security definition/requirement in OpenAPI. |
| Exploring OpenAPI UI Alternatives - Scalar | Implemented | `MapScalarApiReference` + scalar options. |

## Priority Next Steps (Recommended)

1. Implement ABAC/policy authorization:
- Add requirements/handlers and integration tests.

2. Add a frontend client module (React):
- Consume auth, entries, habits, tags, and HATEOAS links.

3. Add webhook module:
- Subscription management + signed delivery + retry policy.

4. Improve ETag strategy for distributed deployment:
- Replace in-memory ETag store with distributed/shared persistence.

5. Generate typed client for DevHabit API from OpenAPI:
- Reduce client-side integration errors and drift.

## Simple Analogy

This matrix is a GPS map:
- Green roads = already built
- Yellow roads = partially paved
- Gray roads = planned routes

You now know exactly where to drive next.

## Common Pitfalls

- Treating partially implemented topics as finished.
- Prioritizing new features before closing architecture gaps (auth policy, webhooks, distributed ETag).
- Forgetting to add tests when implementing missing topics.

## Practical Exercises

1. Pick one `Partially Implemented` topic and write a mini implementation plan in this repository context.
2. Pick one `Not Implemented` topic and define minimal API contract + test strategy.
3. Re-run this matrix after your next implementation cycle and update statuses.

## End of Guide

Return to [README](./README.md) and choose your next implementation milestone.
