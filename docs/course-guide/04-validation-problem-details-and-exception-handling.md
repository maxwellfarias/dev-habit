# 04 - Validation, Problem Details, and Exception Handling

## Goal

Understand how `DevHabit` protects itself from bad input and unexpected failures while still returning clear, client-friendly API responses.

By the end of this module, you should be able to explain:

- where validation rules live
- how controllers trigger validation
- how validation errors become Problem Details responses
- how unexpected exceptions are handled globally
- why this design keeps controllers simpler and responses more consistent

## Course Topics Covered

- REST API validation
- Problem Details
- Exception handling

## Where This Appears In The Repository

The most useful files for this chapter are:

- `src/DevHabit.Api/DependencyInjection.cs`
- `src/DevHabit.Api/Middlewares/ValidationExceptionHandler.cs`
- `src/DevHabit.Api/Middlewares/GlobalExceptionHandler.cs`
- `src/DevHabit.Api/Dtos/Entries/CreateEntryDtoValidator.cs`
- `src/DevHabit.Api/Dtos/Tags/CreateTagDtoValidator.cs`
- `src/DevHabit.Api/Dtos/Users/UpdateProfileDtoValidator.cs`
- `src/DevHabit.Api/Dtos/Habits/HabitsParametersValidator.cs`
- `src/DevHabit.Api/Controllers/EntriesController.cs`
- `src/DevHabit.Api/Controllers/HabitsController.cs`
- `test/DevHabit.IntegrationTests/Tests/CrossCuttingTests.cs`
- `test/DevHabit.IntegrationTests/Tests/HabitsController/CreateHabitsControllerTests.cs`
- `test/DevHabit.UnitTests/Dtos/Entries/CreateEntryDtoValidatorTests.cs`

## Why Validation Matters In A REST API

A REST API is a public boundary.  
That means clients can send:

- missing fields
- invalid values
- values in the wrong range
- inconsistent combinations of data

If the server accepts bad input too easily, the whole system becomes harder to trust.

Simple analogy:

- validation is the airport security check
- DTOs are the passengers arriving at the gate
- Problem Details is the official explanation of why entry was refused

## Validation Rules Live Near The Contract

This project uses FluentValidation.  
That means validation rules are placed in dedicated validator classes instead of being scattered through controllers.

### Example: Entry Creation Validation

Source: `src/DevHabit.Api/Dtos/Entries/CreateEntryDtoValidator.cs`

```csharp
public sealed class CreateEntryDtoValidator : AbstractValidator<CreateEntryDto>
{
    public CreateEntryDtoValidator()
    {
        RuleFor(x => x.HabitId)
            .NotEmpty()
            .WithMessage("Habit ID must not be empty");

        RuleFor(x => x.Value)
            .NotEmpty()
            .WithMessage("Value must not be empty")
            .GreaterThanOrEqualTo(0)
            .WithMessage("Value must be greater than or equal to 0");

        RuleFor(x => x.Date)
            .NotEmpty()
            .WithMessage("Date must not be empty")
            .Must(date => date <= DateOnly.FromDateTime(DateTime.UtcNow))
            .WithMessage("Date can not be in the future");
    }
}
```

What this code does:

- requires a habit ID
- requires a non-negative value
- rejects dates in the future

Why it matters:

- the controller does not need to manually check every field
- the rules stay close to the request contract

Course concept this teaches:

- validation belongs to the API contract, not just to controller implementation details

### Another Example: Tag Validation

Source: `src/DevHabit.Api/Dtos/Tags/CreateTagDtoValidator.cs`

```csharp
public sealed class CreateTagDtoValidator : AbstractValidator<CreateTagDto>
{
    public CreateTagDtoValidator()
    {
        RuleFor(x => x.Name)
            .NotEmpty()
            .WithMessage("Tag name must not be empty")
            .Length(3, 50)
            .WithMessage("Tag name must be between 3 and 50 characters");

        RuleFor(x => x.Description)
            .MaximumLength(50)
            .WithMessage("Tag description can not exceed 50 characters");
    }
}
```

What this code does:

- enforces a name length
- limits description length

Why it matters:

- different DTOs can have different rules without turning the controllers into large `if` blocks

### Query Parameter Validation Also Uses Validators

Source: `src/DevHabit.Api/Dtos/Habits/HabitsParametersValidator.cs`

```csharp
public sealed class HabitsParametersValidator : AbstractValidator<HabitsParameters>
{
    public HabitsParametersValidator()
    {
        RuleFor(x => x.Page)
            .GreaterThan(0)
            .WithMessage("Page must be greater than 0");

        RuleFor(x => x.PageSize)
            .InclusiveBetween(1, 50)
            .WithMessage("Page size must be between 1 and 50");
    }
}
```

What this code does:

- validates query string inputs such as paging options

Why it matters:

- validation is not only for JSON request bodies
- query strings are also part of the public API contract

## How Validators Become Available

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddValidatorsFromAssemblyContaining<IApiMarker>();
```

What this code does:

- scans the API assembly and registers validator classes automatically

Why it matters:

- new validators can be added without manual registration every time

Course concept this teaches:

- dependency injection keeps cross-cutting infrastructure centralized

## How Controllers Trigger Validation

The controller receives the validator through dependency injection and calls `ValidateAndThrowAsync(...)`.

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

What this code does:

- delegates shape/range validation to FluentValidation
- keeps controller logic focused on business flow
- performs an additional domain check after DTO validation

Why it matters:

- not every invalid request is the same kind of invalid
- DTO validation checks format and rules
- controller logic can still check relationships and business conditions

Course concept this teaches:

- validation often happens in layers

## Problem Details Is Registered Once For The Whole API

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddProblemDetails(options => options.CustomizeProblemDetails = context =>
{
    context.ProblemDetails.Extensions.TryAdd("requestId", context.HttpContext.TraceIdentifier);
});

builder.Services.AddExceptionHandler<ValidationExceptionHandler>();
builder.Services.AddExceptionHandler<GlobalExceptionHandler>();
```

What this code does:

- enables Problem Details support for the whole application
- adds a `requestId` extension to help with debugging
- registers two exception handlers

Why it matters:

- clients get a predictable error format
- support and debugging become easier because each failure includes request context

Course concept this teaches:

- error formatting should be centralized, not reinvented inside every controller

## Validation Exceptions Become Structured `400 Bad Request` Responses

Source: `src/DevHabit.Api/Middlewares/ValidationExceptionHandler.cs`

```csharp
if (exception is not ValidationException validationException)
{
    return false;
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

if (validationException.Errors.Any())
{
    Dictionary<string, string[]> errors = validationException.Errors
        .GroupBy(x => x.PropertyName)
        .ToDictionary(
            g => ToCamelCase(g.Key),
            g => g.Select(x => x.ErrorMessage).ToArray());

    context.ProblemDetails.Extensions.Add("errors", errors);
}
```

What this code does:

- catches FluentValidation exceptions
- turns them into an HTTP `400` response
- groups field-level errors into an `errors` object
- converts property names to camelCase so the response matches JSON conventions

Why it matters:

- clients receive machine-readable error information
- field names line up better with JSON payload names

Course concept this teaches:

- validation should produce helpful, structured feedback instead of vague strings

## Unexpected Exceptions Still Become Safe Responses

Source: `src/DevHabit.Api/Middlewares/GlobalExceptionHandler.cs`

```csharp
public ValueTask<bool> TryHandleAsync(
    HttpContext httpContext,
    Exception exception,
    CancellationToken cancellationToken)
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

What this code does:

- acts as the fallback handler
- hides internal exception details from the client
- still returns a consistent Problem Details response

Why it matters:

- clients should not receive raw stack traces
- the API stays safer and more predictable

Course concept this teaches:

- exception handling is partly about security and partly about consistency

## The Request Pipeline Uses The Exception Handlers Globally

Source: `src/DevHabit.Api/Program.cs`

```csharp
app.UseExceptionHandler();
```

What this code does:

- activates the registered exception handling pipeline for all requests

Why it matters:

- controllers do not need custom `try/catch` blocks for common validation and failure formatting

## Problem Details In Real Tests

### Cross-Cutting Error Contract

Source: `test/DevHabit.IntegrationTests/Tests/CrossCuttingTests.cs`

```csharp
Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
Assert.Equal(MediaTypeNames.Application.ProblemJson, response.Content.Headers.ContentType?.MediaType);

Dictionary<string, object>? problem = await response.Content.ReadFromJsonAsync<Dictionary<string, object>>();

Assert.True(problem.ContainsKey("type"));
Assert.True(problem.ContainsKey("title"));
Assert.True(problem.ContainsKey("status"));
Assert.True(problem.ContainsKey("detail"));
Assert.True(problem.ContainsKey("errors"));
Assert.True(problem.ContainsKey("traceId"));
Assert.True(problem.ContainsKey("requestId"));
```

What this test proves:

- invalid requests return `application/problem+json`
- the payload contains the expected standard fields
- the custom `requestId` extension is present

### Invalid Body Example

Source: `test/DevHabit.IntegrationTests/Tests/HabitsController/CreateHabitsControllerTests.cs`

```csharp
Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);

ValidationProblemDetails? problem = await response.Content.ReadFromJsonAsync<ValidationProblemDetails>();

Assert.NotNull(problem);
Assert.Equal(StatusCodes.Status400BadRequest, problem.Status);
Assert.Equal("Bad Request", problem.Title);
Assert.Equal(2, problem.Errors.Count);
```

What this test proves:

- invalid input returns `400`
- the response includes field-level validation information

### Unit Test Example For Validator Rules

Source: `test/DevHabit.UnitTests/Dtos/Entries/CreateEntryDtoValidatorTests.cs`

```csharp
ValidationResult result = await _sut.ValidateAsync(dto);

Assert.False(result.IsValid);
ValidationFailure validationFailure = Assert.Single(result.Errors);
Assert.Equal(nameof(CreateEntryDto.HabitId), validationFailure.PropertyName);
```

What this test proves:

- the rule itself can be tested without running the whole API

Why it matters:

- validation can be verified quickly at the unit-test layer

## A Helpful Mental Model For Error Handling

When reading this project, think of invalid requests in three layers:

1. **Contract validation**
   DTO and query validators reject malformed input.
2. **Business validation**
   Controllers may still reject requests that reference missing related resources or violate domain rules.
3. **Unexpected failures**
   Global exception handling prevents the API from returning random or unsafe errors.

This mental model makes the code much easier to reason about.

## Common Mistakes

- Writing validation directly inside every controller action
- Returning plain strings like `"Invalid input"` instead of structured Problem Details
- Leaking raw exception details to the client
- Validating only JSON bodies and forgetting query parameters
- Mixing field-name conventions between C# and JSON

## Exercises

1. Open `CreateEntryDtoValidator` and list every rule that must pass before an entry can be created.
2. Trace the call flow for `EntriesController.CreateEntry` from `ValidateAndThrowAsync(...)` to the possible `Problem(...)` response when a habit is missing.
3. Open `ValidationExceptionHandler` and explain how `PropertyName` becomes camelCase in the final error payload.
4. Read `CrossCuttingTests.Api_ShouldReturnProblemDetails_WhenAnErrorOccurs` and list every field the test expects in the response.
5. Send an invalid request to `POST /api/habits` and compare the response with the handler and validator code.

## Summary

`DevHabit` handles invalid requests in a structured way:

- FluentValidation defines rules
- controllers trigger validation
- validation exceptions become `400 Bad Request` Problem Details responses
- unhandled exceptions become safe, generic Problem Details responses

This design has two big advantages:

- the controllers stay focused on business behavior
- clients get predictable error contracts

The next module builds on this by showing how read endpoints support searching, filtering, sorting, pagination, and data shaping.
