# 00 - Introduction and Learning Strategy

## Why This Chapter Exists

Before jumping into endpoints, you need a map:
- What you are building
- How this repository is structured
- How to study efficiently without watching every lesson

This chapter covers:
- Agenda, instructor-style orientation, and course structure
- How to use this guide
- How the project is organized for learning

## What You Are Building In DevHabit

You are working with a production-style ASP.NET Core REST API that includes:
- Resource CRUD
- Authentication and authorization
- Versioning and HATEOAS
- Background jobs
- External API integration
- Unit/integration/functional tests

## Project Orientation in Code

### Snippet 1: Startup Pipeline Entry Point

Source: `src/DevHabit.Api/Program.cs`

```csharp
var builder = WebApplication.CreateBuilder(args);

// Register all application layers and cross-cutting services.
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

app.UseExceptionHandler();
app.UseAuthentication();
app.UseAuthorization();
app.MapControllers();
```

What to notice:
- ASP.NET Core separates service registration (`builder...`) from request pipeline (`app...`).
- The order of middleware matters.

### Snippet 2: Solution Shape

Source: `DevHabit.slnx`

```xml
<Folder Name="/src/">
  <Project Path="src/DevHabit.Api/DevHabit.Api.csproj" />
</Folder>

<Folder Name="/test/">
  <Project Path="test/DevHabit.FunctionalTests/DevHabit.FunctionalTests.csproj" />
  <Project Path="test/DevHabit.IntegrationTests/DevHabit.IntegrationTests.csproj" />
  <Project Path="test/DevHabit.UnitTests/DevHabit.UnitTests.csproj" />
</Folder>
```

What to notice:
- API code and tests are clearly separated.
- You can study features and immediately verify them through tests.

## Recommended Study Loop

1. Read one chapter.
2. Open referenced files.
3. Run one real HTTP request from `src/DevHabit.Api/Requests`.
4. Run related tests.
5. Summarize what changed in your own words.

## Simple Analogy

Learning this project is like learning to drive in a real city, not in an empty parking lot.
- A toy API teaches syntax.
- This project teaches real-world traffic: auth, errors, versioning, jobs, and tests.

## Common Pitfalls

- Trying to memorize everything before running anything.
- Reading controllers without reading `Program.cs` and `DependencyInjection.cs` first.
- Ignoring tests, even though they are one of the best forms of documentation.

## Practical Exercises

1. Open `Program.cs` and list middleware in execution order.
2. Open `DependencyInjection.cs` and group methods by concern (API, DB, auth, jobs, etc.).
3. Run `dotnet test` and identify the three testing layers by project name.

## Next Chapter

Continue with [01 - REST Introduction](./01-rest-introduction.md).
