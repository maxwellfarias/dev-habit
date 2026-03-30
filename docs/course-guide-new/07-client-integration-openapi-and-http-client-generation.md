# 07 - Client Integration, OpenAPI, and HTTP Client Generation

## Learning Goals

By the end of this chapter, you should understand:
- How clients consume this API in practice
- How HATEOAS can guide client behavior
- How OpenAPI helps with discoverability and client generation
- How Refit is used in this repository for typed HTTP clients
- What is missing for a React UI in this repo and how to add it

## Current Client-Facing Assets in Repository

Even without a frontend app in this repo, client integration is supported by:
- `.http` request collections in `src/DevHabit.Api/Requests`
- Swagger and Scalar UIs
- Versioned and documented endpoints
- Refit typed clients for external integration (GitHub)

## HATEOAS and Client Behavior

### Snippet 1: Link Relations Contract

Source: `src/DevHabit.Api/Common/Hateoas/LinkRelations.cs`

```csharp
internal static class LinkRelations
{
    public const string Self = "self";
    public const string Create = "create";
    public const string Update = "update";
    public const string Delete = "delete";
    public const string PreviousPage = "previous-page";
    public const string NextPage = "next-page";
    public const string CreateBatch = "create-batch";
}
```

### Snippet 2: Entries Collection Links

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
private ICollection<LinkDto> CreateLinksForEntries(EntriesParameters parameters, bool hasPreviousPage, bool hasNextPage)
{
    ICollection<LinkDto> links =
    [
        _linkService.Create(nameof(GetEntries), LinkRelations.Self, HttpMethods.Get, new { ... }),
        _linkService.Create(nameof(GetStats), LinkRelations.Stats, HttpMethods.Get),
        _linkService.Create(nameof(CreateEntry), LinkRelations.Create, HttpMethods.Post),
        _linkService.Create(nameof(CreateEntryBatch), LinkRelations.CreateBatch, HttpMethods.Post),
    ];

    ...
}
```

Client implication:
- A client can decide next actions from links, not hardcoded endpoint assumptions.

## Batch Resource Creation for Client Efficiency

### Snippet 3: Batch Endpoint

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
[HttpPost("batch")]
public async Task<IActionResult> CreateEntryBatch(CreateEntryBatchDto createEntryBatchDto, ...)
{
    await validator.ValidateAndThrowAsync(createEntryBatchDto, cancellationToken);

    List<Entry> entries = createEntryBatchDto.Entries
        .Select(x => x.ToEntity(userId))
        .ToList();

    _dbContext.Entries.AddRange(entries);
    await _dbContext.SaveChangesAsync(cancellationToken);

    return CreatedAtAction(nameof(GetEntries), entryDtos);
}
```

Why this matters for UI clients:
- Fewer HTTP roundtrips when submitting multiple entries.

## OpenAPI as Integration Contract

### Snippet 4: Swagger/OpenAPI Middleware

Source: `src/DevHabit.Api/Program.cs`

```csharp
app.UseSwagger();
app.UseSwaggerUI();
app.MapScalarApiReference();
```

### Snippet 5: Security Scheme in OpenAPI

Source: `src/DevHabit.Api/Configurations/Swagger/ConfigureSwaggerGenOptions.cs`

```csharp
options.AddSecurityDefinition("Bearer", new()
{
    Name = "Authorization",
    Description = "Introduce a valid token",
    In = ParameterLocation.Header,
    Type = SecuritySchemeType.Http,
    Scheme = JwtBearerDefaults.AuthenticationScheme,
    BearerFormat = "JWT",
});
```

## HTTP Client Generation with Refit

### Snippet 6: Refit Interface

Source: `src/DevHabit.Api/Services/GitHub/IGitHubApi.cs`

```csharp
[Headers("Accept: application/vnd.github+json", "User-Agent: DevHabit/1.0")]
public interface IGitHubApi
{
    [Get("/user")]
    Task<ApiResponse<GitHubUserProfileDto>> GetUserProfileAsync(
        [Authorize(scheme: "Bearer")] string accessToken,
        CancellationToken cancellationToken = default);
}
```

### Snippet 7: Refit Registration

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddRefitClient<IGitHubApi>(new()
{
    ContentSerializer = new NewtonsoftJsonContentSerializer(new()
    {
        ContractResolver = new DefaultContractResolver
        {
            NamingStrategy = new SnakeCaseNamingStrategy(),
        },
    }),
})
.ConfigureHttpClient(client =>
{
    client.BaseAddress = new(builder.Configuration.GetValue<string>("GitHub:BaseUrl")!);
});
```

## Gap Note: React Client Application

Status in repository:
- Not implemented.
- Course topic exists, but this repo is backend-only.

### Implementation Blueprint: Add a React Client in This Codebase

1. Create a frontend folder at repo root:
- `src/DevHabit.Web` (or `client/`)

2. Bootstrap with Vite + React + TypeScript.

3. Add auth token flow:
- Login form uses `/api/auth/login`
- Store access token securely (memory + refresh strategy)

4. Build core pages:
- Habits list/detail/create/update
- Entries list/create/batch/stats
- Tags and habit-tag management

5. Add HATEOAS support mode:
- If response includes links, drive UI actions using link relations.

6. Add generated client option:
- Generate typed client from OpenAPI (`swagger/{version}/swagger.json`) using NSwag or OpenAPI Generator.

7. Configure CORS for frontend origin in `Cors:AllowedOrigins`.

8. Add integration tests for backend+frontend contract (optional, via Playwright/Cypress).

## Simple Analogy

OpenAPI is a restaurant menu, and HTTP client generation is pre-printing order forms.
- Without them: every customer writes custom notes.
- With them: ordering is faster, safer, and consistent.

## Common Pitfalls

- Building UI assumptions that ignore API version/media type behavior.
- Hardcoding endpoint URLs/actions instead of using links where available.
- Forgetting token refresh handling in long sessions.

## Practical Exercises

1. Use Swagger UI to authenticate with JWT and call one protected endpoint.
2. Use `entry.http` to create a batch request and compare effort with multiple single requests.
3. Implement a tiny local console/test client that calls one endpoint using generated/OpenAPI-first models.

## Next Chapter

Continue with [08 - Advanced REST API Concerns](./08-advanced-rest-api-concerns.md).
