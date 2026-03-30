# 11 - Advanced REST Concerns

## Goal

Learn production-level API concerns implemented in DevHabit: caching, concurrency checks, resilience, rate limiting, idempotency, and webhook strategy.

## Concepts Covered

- HTTP caching
- Optimistic locking and concurrency control
- Cursor pagination (advanced usage)
- Refit and automatic HTTP client generation
- HTTP resilience (Polly via .NET resilience handlers)
- Rate limiting
- Idempotence
- Webhooks (concept coverage)

## Code Walkthrough

### 1) Response caching

Source: `src/DevHabit.Api/Controllers/TagsController.cs`

```csharp
[ResponseCache(Duration = 120, VaryByHeader = "Accept")]
public sealed class TagsController(...) : ControllerBase
{
    ...
}
```

Key point:

- Cache can vary by media type representation, not only URL.

### 2) ETag middleware and optimistic concurrency

Source: `src/DevHabit.Api/Middlewares/ETagMiddleware.cs`

```csharp
string? ifMatch = context.Request.Headers.IfMatch.FirstOrDefault()?.Trim('"');

if (ConcurrencyCheckMethods.Contains(context.Request.Method) && !string.IsNullOrWhiteSpace(ifMatch))
{
    string currentETag = InMemoryETagStore.GetETag(resourceUri);

    if (!string.IsNullOrWhiteSpace(currentETag) && ifMatch != currentETag)
    {
        context.Response.StatusCode = StatusCodes.Status412PreconditionFailed;
        context.Response.ContentLength = 0;
        return;
    }
}
```

Key point:

- `If-Match` allows optimistic concurrency checks before `PUT`/`PATCH`.

### 3) Conditional GET with ETag

Source: `src/DevHabit.Api/Middlewares/ETagMiddleware.cs`

```csharp
if (context.Request.Method == HttpMethods.Get && clientETag is not null && clientETag == etag)
{
    context.Response.StatusCode = StatusCodes.Status304NotModified;
    context.Response.Body = originalStream;
    context.Response.ContentLength = 0;
    return;
}
```

Key point:

- Clients can avoid downloading unchanged payloads.

### 4) Rate limiting policy

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
options.AddPolicy("default", httpContext =>
{
    string? identityId = httpContext.User.GetIdentityId();

    if (!string.IsNullOrWhiteSpace(identityId))
    {
        return RateLimitPartition.GetTokenBucketLimiter(identityId, _ => new()
        {
            TokenLimit = 100,
            ReplenishmentPeriod = TimeSpan.FromMinutes(1),
            TokensPerPeriod = 25,
            QueueLimit = 5,
        });
    }

    return RateLimitPartition.GetFixedWindowLimiter("anonymous", _ => new()
    {
        PermitLimit = 10,
        Window = TimeSpan.FromMinutes(1),
    });
});
```

Key point:

- Authenticated and anonymous users can have different rate policies.

### 5) Idempotent create operations

Source: `src/DevHabit.Api/Common/Idempotency/IdempotentRequestAttribute.cs`

```csharp
private const string IdempotencyKeyHeader = "Idempotency-Key";

if (!hasHeader || !isValidGuid)
{
    context.Result = new BadRequestObjectResult(problemDetails);
    return;
}

IdempotencyCacheEntry? cachedEntry = cache.Get<IdempotencyCacheEntry?>(cacheKey);
if (cachedEntry is not null)
{
    context.Result = cachedEntry.Result; // Return same result for replay
    return;
}
```

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
[HttpPost]
[IdempotentRequest] // Applied to entry creation
public async Task<ActionResult<EntryDto>> CreateEntry(...) { ... }
```

### 6) Resilience for outbound HTTP calls

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddHttpClient()
    .ConfigureHttpClientDefaults(options => options.AddStandardResilienceHandler());
```

Key point:

- Standard resilience handler applies retry/timeout/circuit-like protections through .NET resilience integration.

### 7) Cursor pagination as advanced strategy

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
[HttpGet("cursor")]
public async Task<IActionResult> GetEntriesCursor(EntriesCursorParameters entriesParameters, ...)
{
    ...
    CollectionResult<EntryDto> paginationResult = await entriesQuery
        .OrderByDescending(x => x.Date)
        .ThenByDescending(x => x.Id)
        .Select(EntryQueries.ProjectToDto())
        .ToCursorPaginationResultAsync(limit, cancellationToken);
    ...
}
```

Key point:

- Cursor style is often better for high-volume, append-heavy datasets.

## Webhooks Coverage

Status: `Not implemented in this repository`  
No inbound webhook endpoint, signature validation, or retry contract exists currently.

Suggested next step:

1. Add `POST /api/webhooks/github`.
2. Validate signature header.
3. Store received event id for idempotency.
4. Queue background processing job.

## Simple Analogy

Advanced API concerns are traffic engineering:

- Caching reduces repeated trips.
- Concurrency checks avoid "last write accidentally wins."
- Rate limiting prevents traffic jams.
- Idempotency prevents duplicate deliveries.

## Common Pitfalls

- Using in-memory ETag/idempotency stores in multi-instance production without distributed backing.
- Forgetting `If-Match` checks on concurrent updates.
- Applying one strict rate limit policy for every user type.
- Ignoring webhook signature verification when adding webhooks.

## Quick Exercise

1. Repeat a `POST /api/entries` request with same `Idempotency-Key`; compare responses.
2. Send `If-None-Match` on a GET and observe `304`.
3. Trigger high-frequency requests on entries endpoint and inspect `429` behavior.

