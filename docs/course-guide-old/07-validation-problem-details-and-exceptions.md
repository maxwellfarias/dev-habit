# 07 - Validation, Problem Details, and Exceptions

## Goal

Understand how input validation and global error handling are implemented so API responses remain predictable and client-friendly.

## Concepts Covered

- REST API validation
- Problem Details standard responses
- Centralized exception handling
- Validation and error consistency patterns

## Code Walkthrough

### 1) DTO validation with FluentValidation

Source: `src/DevHabit.Api/Dtos/Habits/CreateHabitDtoValidator.cs`

```csharp
public sealed class CreateHabitDtoValidator : AbstractValidator<CreateHabitDto>
{
    public CreateHabitDtoValidator()
    {
        RuleFor(x => x.Name)
            .NotEmpty().WithMessage("Habit name must not be empty")
            .Length(3, 100).WithMessage("Habit name must be between 3 and 100 characters");

        RuleFor(x => x.Target.Value)
            .GreaterThan(0).WithMessage("Target value must be greater than 0");

        RuleFor(x => x.EndDate)
            .Must(date => date is null || date.Value > DateOnly.FromDateTime(DateTime.UtcNow))
            .WithMessage("End date must be in the future");
    }
}
```

Key point:

- Rules stay close to contract classes and can evolve independently of controllers.

### 2) Validation execution in controller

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
    ...
}
```

Key point:

- Controller logic is short because validation is delegated.

### 3) Problem Details registration

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddProblemDetails(options => options.CustomizeProblemDetails = context =>
{
    // Add request id so clients can correlate logs and failures
    context.ProblemDetails.Extensions.TryAdd("requestId", context.HttpContext.TraceIdentifier);
});

builder.Services.AddExceptionHandler<ValidationExceptionHandler>();
builder.Services.AddExceptionHandler<GlobalExceptionHandler>();
```

Key point:

- Problem Details is configured once and reused by exception handlers.

### 4) Validation exception -> structured 400 payload

Source: `src/DevHabit.Api/Middlewares/ValidationExceptionHandler.cs`

```csharp
if (exception is not ValidationException validationException)
{
    return false; // Let other handlers process
}

httpContext.Response.StatusCode = StatusCodes.Status400BadRequest;

Dictionary<string, string[]> errors = validationException.Errors
    .GroupBy(x => x.PropertyName)
    .ToDictionary(
        g => ToCamelCase(g.Key),
        g => g.Select(x => x.ErrorMessage).ToArray());

context.ProblemDetails.Extensions.Add("errors", errors);
```

Key point:

- Clients get field-level error details instead of generic "bad request" text.

### 5) Global exception fallback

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

Key point:

- Unexpected exceptions are still transformed into safe, consistent API responses.

## Why Problem Details Helps Clients

Instead of many custom error formats, clients can always expect:

- `type`, `title`, `status`, `detail`
- plus optional extensions (`errors`, `requestId`)

That makes client error handling and debugging much easier.

## Simple Analogy

Validation is airport security:

- Inputs are checked before entering the system.
- If something is wrong, the passenger gets a clear reason.
- Global handler is the "last safety desk" for unexpected incidents.

## Common Pitfalls

- Doing ad-hoc validation inside controllers only.
- Returning plain strings for errors.
- Leaking raw exception details to clients.
- Inconsistent field naming in validation errors.

## Quick Exercise

1. Send invalid data to `POST /api/habits`.
2. Inspect the returned Problem Details payload.
3. Find where each payload field is produced (`validator`, exception handler, ProblemDetails customization).

