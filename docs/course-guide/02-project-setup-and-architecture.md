# 02 - Project Setup and Architecture

## Goal

Understand how the project is organized, how the ASP.NET Core pipeline is assembled, and how environment setup works for local and Docker-based development.

## Concepts Covered

- Project setup
- Solution and folder structure
- Startup and middleware pipeline
- Dependency injection and service registration
- Configuration (`appsettings`, env vars)
- Docker development setup

## Code Walkthrough

### 1) Startup composition

Source: `src/DevHabit.Api/Program.cs`

```csharp
var builder = WebApplication.CreateBuilder(args);

// Service registration by concern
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

// Request pipeline order matters
app.UseExceptionHandler();
app.UseCors(CorsOptions.PolicyName);
app.UseAuthentication();
app.UseAuthorization();
app.UseRateLimiter();
app.UseEtagCaching();
app.MapControllers();
```

Key idea:

- In ASP.NET Core, registration (`builder.Services...`) and request pipeline (`app.Use...`) are separate and both are critical.

### 2) Modular dependency injection

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
public static WebApplicationBuilder AddApiServices(this WebApplicationBuilder builder)
{
    builder.Services.AddControllers(options =>
    {
        options.ReturnHttpNotAcceptable = true; // 406 if media type is unsupported
    })
    .AddNewtonsoftJson(options =>
    {
        options.SerializerSettings.ContractResolver = new CamelCasePropertyNamesContractResolver();
    });

    builder.Services.AddApiVersioning(...).AddMvc().AddApiExplorer();
    builder.Services.AddSwaggerGen();
    builder.Services.AddResponseCaching();

    return builder;
}
```

Key idea:

- Service configuration is split into extension methods by responsibility (`API`, `Database`, `Auth`, `Jobs`, etc.), making the startup easier to maintain.

### 3) Environment configuration

Source: `src/DevHabit.Api/appsettings.Development.json`

```json
{
  "ConnectionStrings": {
    "Database": "your-database-connection-string-here"
  },
  "Jwt": {
    "Issuer": "dev-habit.api",
    "Audience": "dev-habit.app",
    "ExpirationInMinutes": 30
  },
  "Encryption": {
    "Key": "your-secret-key-here-that-should-also-be-exactly-32-bytes-or-44-characters-in-base64-long"
  },
  "GitHub": {
    "BaseUrl": "https://api.github.com"
  }
}
```

Key idea:

- Strongly typed options classes are bound from config sections (`JwtAuthOptions`, `EncryptionOptions`, etc.).

### 4) Docker development support

Source: `docker-compose.debug.yml`

```yaml
services:
  devhabit.api:
    build:
      context: .
      dockerfile: src/DevHabit.Api/Dockerfile
      target: ${DOCKER_BUILD_TARGET}
    environment:
      ASPNETCORE_ENVIRONMENT: ${ENVIRONMENT}
      ConnectionStrings__Database: "Server=${POSTGRES_SERVER};Port=${POSTGRES_PORT};..."
    depends_on:
      devhabit.postgres:
        condition: service_healthy
```

Key idea:

- The API can run with infrastructure in containers, while still using the same application code.

## Practical Architecture Map

- `Controllers`: HTTP endpoints and orchestration logic
- `Dtos`: contracts for requests, responses, query parameters
- `Entities`: persistence model
- `Database`: EF Core contexts and entity configurations
- `Services`: reusable domain/integration services (tokens, encryption, GitHub, links)
- `Middlewares`: cross-cutting HTTP behavior (exceptions, ETag)
- `Jobs`: background processing via Quartz
- `Common` + `Extensions`: utilities for HATEOAS, shaping, pagination, sorting, auth helpers
- `test/*`: unit, integration, functional tests

## Simple Analogy

Think of the project as a restaurant:

- `Program.cs` is opening checklist + service flow.
- DI registration is hiring and assigning staff.
- Middleware pipeline is kitchen workflow order.
- Controllers are waiters taking requests and returning responses.

## Common Pitfalls

- Putting everything directly in `Program.cs` and losing maintainability.
- Registering services but forgetting to add middleware that activates behavior.
- Hardcoding secrets in source files.
- Confusing app config keys with environment variable format (`Section__Key`).

## Quick Exercise

1. Trace one request path in order: `UseExceptionHandler -> UseAuthentication -> UseAuthorization -> MapControllers`.
2. Find where JWT options are bound and where they are used.
3. Start the app once locally and once with Docker debug compose, then compare configuration sources.

