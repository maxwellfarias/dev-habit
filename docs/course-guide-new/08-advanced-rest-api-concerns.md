# 08 - Advanced REST API Concerns

## Learning Goals

By the end of this chapter, you should understand:
- HTTP caching and conditional requests
- Optimistic locking and concurrency checks
- Rate limiting and idempotency
- Resilience in outbound HTTP calls
- Cursor pagination as a high-scale pattern
- Webhooks topic status in this repository

## HTTP Caching and Conditional Requests

### Snippet 1: Response Cache Attribute

Source: `src/DevHabit.Api/Controllers/TagsController.cs`

```csharp
[ResponseCache(Duration = 120, VaryByHeader = "Accept")]
public sealed class TagsController(...) : ControllerBase
{
    ...
}
```

### Snippet 2: ETag Middleware Core

Source: `src/DevHabit.Api/Middlewares/ETagMiddleware.cs`

```csharp
string? clientETag = context.Request.Headers.IfNoneMatch.FirstOrDefault()?.Trim('"');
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

...

if (context.Request.Method == HttpMethods.Get && clientETag is not null && clientETag == etag)
{
    context.Response.StatusCode = StatusCodes.Status304NotModified;
    context.Response.ContentLength = 0;
    return;
}
```

Interpretation:
- `If-None-Match` supports cache revalidation (`304`).
- `If-Match` supports optimistic concurrency (`412`).

## Rate Limiting

### Snippet 3: API Rate Limiter Policy

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddRateLimiter(options =>
{
    options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;

    options.OnRejected = async (context, cancellationToken) =>
    {
        if (context.Lease.TryGetMetadata(MetadataName.RetryAfter, out TimeSpan retryAfter))
        {
            context.HttpContext.Response.Headers.RetryAfter = $"{retryAfter.TotalSeconds}";
            ... // Writes ProblemDetails body
        }
    };

    options.AddPolicy("default", httpContext =>
    {
        string? identityId = httpContext.User.GetIdentityId();
        ...
    });
});
```

### Snippet 4: Endpoint-Level Enablement

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
[EnableRateLimiting("default")]
public sealed class EntriesController(...) : ControllerBase
{
    ...
}
```

## Idempotency for Safe Retries

### Snippet 5: Idempotent Attribute on Create

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
[HttpPost]
[IdempotentRequest]
public async Task<ActionResult<EntryDto>> CreateEntry(...) { ... }
```

### Snippet 6: Idempotency-Key Enforcement

Source: `src/DevHabit.Api/Common/Idempotency/IdempotentRequestAttribute.cs`

```csharp
private const string IdempotencyKeyHeader = "Idempotency-Key";

bool hasHeader = context.HttpContext.Request.Headers.TryGetValue(
    IdempotencyKeyHeader,
    out StringValues idempotencyKeyValue);

bool isValidGuid = Guid.TryParse(idempotencyKeyValue, out Guid idempotencyKey);

if (!hasHeader || !isValidGuid)
{
    context.Result = new BadRequestObjectResult(problemDetails);
    return;
}
```

## Resilience in Outbound HTTP

### Snippet 7: Standard Resilience Handler

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddHttpClient()
    .ConfigureHttpClientDefaults(options => options.AddStandardResilienceHandler());
```

Meaning:
- Outbound calls gain retry/timeout/circuit-breaker behavior through .NET resilience stack.

## Cursor Pagination (Advanced Scalability)

Cursor pagination is implemented for entries and is generally more stable than offset pagination under heavy write activity.

Reference:
- `src/DevHabit.Api/Controllers/EntriesController.cs` (`GET /api/entries/cursor`)
- `src/DevHabit.Api/Dtos/Entries/EntryCursorDto.cs`

## Gap Note: Webhooks

Status in repository:
- Not implemented.
- Course topic exists, but there is no webhook receiver or sender endpoint currently.

### Implementation Blueprint: Add Webhooks to DevHabit

1. Define webhook event model:
- `EntryCreated`, `HabitCompleted`, `ImportFinished`, etc.

2. Add subscriber management resource:
- `POST /api/webhooks/subscriptions`
- `GET /api/webhooks/subscriptions`
- `DELETE /api/webhooks/subscriptions/{id}`

3. Add delivery service:
- Sign payload with HMAC secret
- Retry with exponential backoff
- Store delivery attempts for observability

4. Trigger events from existing flows:
- Entry creation, import completion, GitHub automation updates

5. Add integration tests:
- Validate signature, retry behavior, and failure handling

## Simple Analogy

Idempotency is like pressing an elevator button:
- Pressing once or five times should still schedule one elevator action.

ETag concurrency is like editing a shared document revision:
- You can save only if your version matches the current revision.

## Common Pitfalls

- Implementing ETag in-memory only and assuming cross-instance consistency in distributed deployments.
- Enabling rate limiting without clear client feedback (`Retry-After`).
- Treating POST as automatically safe for retries without idempotency key patterns.
- Using offset pagination for very large and fast-changing datasets when cursor is better.

## Practical Exercises

1. Create an entry without `Idempotency-Key` and inspect the error response.
2. Re-send the same POST with same idempotency key and compare behavior.
3. Send `If-None-Match` and `If-Match` headers manually to test `304` and `412` paths.

## Next Chapter

Continue with [09 - Asynchronous REST APIs and Background Jobs](./09-asynchronous-rest-apis-and-background-jobs.md).
