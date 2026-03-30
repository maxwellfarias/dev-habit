# 06 - Authentication and Authorization

## Learning Goals

By the end of this chapter, you should understand:
- How users are registered and authenticated
- How JWT and refresh tokens are issued and validated
- How owner-based authorization is enforced
- How role-based authorization is applied in controllers
- What is implemented for RBAC and what is still missing for ABAC

## Identity + JWT Configuration

### Snippet 1: Identity and JWT Setup

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddIdentity<IdentityUser, IdentityRole>()
    .AddEntityFrameworkStores<ApplicationIdentityDbContext>();

builder.Services.AddAuthentication(options =>
{
    options.DefaultScheme = JwtBearerDefaults.AuthenticationScheme;
    options.DefaultAuthenticateScheme = JwtBearerDefaults.AuthenticationScheme;
    options.DefaultChallengeScheme = JwtBearerDefaults.AuthenticationScheme;
})
.AddJwtBearer(options =>
{
    options.MapInboundClaims = false;

    options.TokenValidationParameters = new()
    {
        ValidIssuer = jwtAuthOptions.Issuer,
        ValidAudience = jwtAuthOptions.Audience,
        IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtAuthOptions.Key)),
        ValidateIssuerSigningKey = true,
        NameClaimType = JwtRegisteredClaimNames.Email,
        RoleClaimType = JwtCustomClaimNames.Role,
    };
});

builder.Services.AddAuthorization();
```

## Registration, Login, Refresh Flows

### Snippet 2: Register Endpoint

Source: `src/DevHabit.Api/Controllers/AuthController.cs`

```csharp
[HttpPost("register")]
public async Task<IActionResult> Register(RegisterUserDto registerUserDto, ...)
{
    await validator.ValidateAndThrowAsync(registerUserDto, cancellationToken);

    IdentityUser identityUser = new()
    {
        UserName = registerUserDto.Name,
        Email = registerUserDto.Email,
    };

    IdentityResult createUserResult = await _userManager.CreateAsync(identityUser, registerUserDto.Password);
    ...

    await _userManager.AddToRoleAsync(identityUser, Roles.Member);

    AccessTokensDto accessTokens = _tokenProvider.Create(tokenRequest);
    ...

    return Ok(accessTokens);
}
```

### Snippet 3: Login Endpoint

Source: `src/DevHabit.Api/Controllers/AuthController.cs`

```csharp
[HttpPost("login")]
public async Task<IActionResult> Login(LoginUserDto loginUserDto, ...)
{
    await validator.ValidateAndThrowAsync(loginUserDto, cancellationToken);

    IdentityUser? identityUser = await _userManager.FindByEmailAsync(loginUserDto.Email);

    if (identityUser is null || !await _userManager.CheckPasswordAsync(identityUser, loginUserDto.Password))
    {
        return Unauthorized();
    }

    AccessTokensDto accessTokens = _tokenProvider.Create(tokenRequest);
    ...

    return Ok(accessTokens);
}
```

### Snippet 4: Refresh Endpoint

Source: `src/DevHabit.Api/Controllers/AuthController.cs`

```csharp
[HttpPost("refresh")]
public async Task<IActionResult> Refresh(RefreshTokenDto refreshTokenDto, ...)
{
    await validator.ValidateAndThrowAsync(refreshTokenDto, cancellationToken);

    RefreshToken? refreshToken = await _identityDbContext.RefreshTokens
        .Include(x => x.User)
        .FirstOrDefaultAsync(x => x.Token == refreshTokenDto.RefreshToken, cancellationToken);

    if (refreshToken is null || refreshToken.ExpiresAtUtc < DateTime.UtcNow)
    {
        return Unauthorized();
    }

    AccessTokensDto accessTokens = _tokenProvider.Create(tokenRequest);
    ...

    return Ok(accessTokens);
}
```

## Token Generation Service

### Snippet 5: Access + Refresh Token Creation

Source: `src/DevHabit.Api/Services/TokenProvider.cs`

```csharp
public AccessTokensDto Create(TokenRequestDto tokenRequest)
{
    return new(GenerateToken(tokenRequest), GenerateRefreshToken());
}

private string GenerateToken(TokenRequestDto tokenRequest)
{
    List<Claim> claims =
    [
        new(JwtRegisteredClaimNames.Sub, tokenRequest.UserId),
        new(JwtRegisteredClaimNames.Email, tokenRequest.Email),
        .. tokenRequest.Roles.Select(role => new Claim(JwtCustomClaimNames.Role, role)),
    ];

    ...
}
```

## Owner Authorization in DevHabit

Controller authorization alone is not enough: DevHabit maps `identity user` to `domain user` and enforces ownership.

### Snippet 6: `RequireUserId` Filter

Source: `src/DevHabit.Api/Common/Auth/RequireUserIdAttribute.cs`

```csharp
public override async Task OnActionExecutionAsync(ActionExecutingContext context, ActionExecutionDelegate next)
{
    UserContext userContext = context.HttpContext.RequestServices.GetRequiredService<UserContext>();

    string? userId = await userContext.GetUserIdAsync(cancellationToken);

    if (string.IsNullOrWhiteSpace(userId))
    {
        context.Result = new UnauthorizedResult();
        return;
    }

    context.HttpContext.Items[AuthConstants.UserId] = userId;
    await next();
}
```

### Snippet 7: Ownership Filtering Pattern

Source: multiple controllers

```csharp
string userId = HttpContext.GetUserId();

Habit? habit = await _dbContext.Habits
    .FirstOrDefaultAsync(x => x.Id == id && x.UserId == userId, cancellationToken);
```

Meaning:
- Even authenticated users only access their own resources.

## Role-Based Authorization (RBAC)

### Snippet 8: Role Attributes

Source: `src/DevHabit.Api/Controllers/UsersController.cs`

```csharp
[Authorize(Roles = Roles.Member)]
public sealed class UsersController(...) : ControllerBase
{
    [HttpGet("{id}")]
    [Authorize(Roles = Roles.Admin)]
    public async Task<IActionResult> GetUserById(string id, ...) { ... }
}
```

Implemented RBAC capabilities:
- `Member` role for normal protected endpoints
- `Admin` role for specific actions

## Gap Note: ABAC / Policy-Based Authorization

Status in repository:
- Partially present conceptually.
- Not implemented with explicit policies/requirements/handlers.

### Implementation Blueprint for ABAC in DevHabit

1. Define policies in `AddAuthorization`:
- Example: `CanReadUserProfile`, `CanManageHabit`.

2. Create requirement classes:
- `ResourceOwnerRequirement`, `SameTenantRequirement`, etc.

3. Create authorization handlers:
- Read route values and DB ownership metadata.

4. Replace or complement role attributes with policy attributes:
- `[Authorize(Policy = "CanManageHabit")]`

5. Add tests:
- Positive and negative policy scenarios in integration tests.

## Simple Analogy

Authentication asks: "Who are you?"
Authorization asks: "What are you allowed to do?"
Owner checks ask: "Is this actually yours?"

## Common Pitfalls

- Implementing only role checks and forgetting ownership checks.
- Keeping refresh tokens without expiry validation.
- Returning too much identity detail in public responses.
- Hard-coding authorization logic in many endpoints instead of policies.

## Practical Exercises

1. Trace full flow: register -> login -> call protected endpoint.
2. Remove bearer token and call `GET /api/habits` to observe `401` behavior.
3. Authenticate with one user, create resource, then fetch with second user and confirm `404` ownership behavior.

## Next Chapter

Continue with [07 - Client Integration, OpenAPI, and HTTP Client Generation](./07-client-integration-openapi-and-http-client-generation.md).
