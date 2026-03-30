# 04 - Validation, Problem Details, and Exception Handling

## Learning Goals

By the end of this chapter, you should understand:
- How FluentValidation is wired into request processing
- How validation errors are converted to Problem Details responses
- How global exceptions are handled consistently
- What error payloads clients can rely on

## Validation in DTO Validators

### Snippet 1: Request DTO Validation Rules

Source: `src/DevHabit.Api/Dtos/Habits/CreateHabitDtoValidator.cs`

```csharp
public sealed class CreateHabitDtoValidator : AbstractValidator<CreateHabitDto>
{
    public CreateHabitDtoValidator()
    {
        RuleFor(x => x.Name)
            .NotEmpty()
            .WithMessage("Habit name must not be empty")
            .Length(3, 100)
            .WithMessage("Habit name must be between 3 and 100 characters");

        RuleFor(x => x.Target.Value)
            .GreaterThan(0)
            .WithMessage("Target value must be greater than 0");

        RuleFor(x => x.EndDate)
            .Must(date => date is null || date.Value > DateOnly.FromDateTime(DateTime.UtcNow))
            .WithMessage("End date must be in the future");
    }
}
```

Why this is important:
- Rules are explicit and testable.
- Validation logic stays out of controllers.

## Validation Trigger in Controllers

### Snippet 2: Validate-And-Throw Pattern

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
public async Task<ActionResult<EntryDto>> CreateEntry(
    CreateEntryDto createEntryDto,
    AcceptHeaderDto acceptHeaderDto,
    IValidator<CreateEntryDto> validator,
    CancellationToken cancellationToken)
{
    string userId = HttpContext.GetUserId();

    // Fail fast if request body is invalid.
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

## Problem Details Registration

### Snippet 3: Central Error Envelope Configuration

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddProblemDetails(options => options.CustomizeProblemDetails = context =>
{
    // Attach request correlation metadata for debugging and observability.
    context.ProblemDetails.Extensions.TryAdd("requestId", context.HttpContext.TraceIdentifier);
});

builder.Services.AddExceptionHandler<ValidationExceptionHandler>();
builder.Services.AddExceptionHandler<GlobalExceptionHandler>();
```

## Custom Validation Exception Handler

### Snippet 4: Validation -> ProblemDetails Mapping

Source: `src/DevHabit.Api/Middlewares/ValidationExceptionHandler.cs`

```csharp
if (exception is not ValidationException validationException)
{
    return false; // Let other handlers process non-validation exceptions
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

Dictionary<string, string[]> errors = validationException.Errors
    .GroupBy(x => x.PropertyName)
    .ToDictionary(
        g => ToCamelCase(g.Key),
        g => g.Select(x => x.ErrorMessage).ToArray());

context.ProblemDetails.Extensions.Add("errors", errors);
```

## Global Exception Handler

### Snippet 5: Fallback Error Contract

Source: `src/DevHabit.Api/Middlewares/GlobalExceptionHandler.cs`

```csharp
public ValueTask<bool> TryHandleAsync(HttpContext httpContext, Exception exception, CancellationToken cancellationToken)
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

## Special Case: PATCH Validation

When JSON Patch mutates a DTO, DevHabit validates `ModelState` and rethrows as `ValidationException` so all errors still flow through the same Problem Details pipeline.

### Snippet 6: PATCH ModelState Conversion

Source: `src/DevHabit.Api/Controllers/HabitsController.cs`

```csharp
patchDocument.ApplyTo(habitDto, ModelState);

if (!TryValidateModel(habitDto))
{
    throw new ValidationException(
    [
        ..ModelState
            .Where(ms => ms.Value?.Errors.Count > 0)
            .SelectMany(ms => ms.Value!.Errors.Select(error => new ValidationFailure(ms.Key, error.ErrorMessage)))
            .ToList()
    ]);
}
```

## Error Contract Shape (What Client Gets)

Typical properties in error responses include:
- `type`
- `title`
- `status`
- `detail`
- `traceId`
- `requestId`
- `errors` (for validation issues)

You can see this asserted in tests:
- `test/DevHabit.IntegrationTests/Tests/CrossCuttingTests.cs`

## Simple Analogy

Think of validation and exception handlers as airport security lanes:
- Validation lane catches predictable request mistakes.
- Exception lane handles unexpected failures.
- Both lanes still produce a standard ticket format (Problem Details) for passengers (clients).

## Common Pitfalls

- Returning ad-hoc error objects from each controller.
- Mixing validation logic into business logic.
- Ignoring camelCase consistency in error field names.
- Throwing raw exceptions without centralized handling.

## Practical Exercises

1. Send invalid payloads for `POST /api/habits` and inspect `errors` object keys.
2. Send invalid `fields` or `sort` query values and compare resulting Problem Details shape.
3. Review `CrossCuttingTests` and list all problem contract properties it expects.

## Next Chapter

Continue with [05 - HATEOAS, Content Negotiation, Versioning, and Change Management](./05-hateoas-content-negotiation-versioning-change-management.md).
