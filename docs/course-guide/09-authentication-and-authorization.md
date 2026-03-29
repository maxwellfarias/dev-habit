# 09 - Authentication and Authorization

## Goal

Understand how users authenticate and how access rules are enforced in DevHabit using ASP.NET Core Identity, JWT, refresh tokens, owner checks, and role-based authorization.

## Concepts Covered

- Authentication in REST APIs
- Adding user resource
- ASP.NET Core Identity integration
- User registration and login
- JWT access tokens
- Refresh tokens
- Owner authorization
- Role-based authorization
- RBAC/ABAC discussion

## Code Walkthrough

### 1) Identity and JWT setup

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddIdentity<IdentityUser, IdentityRole>()
    .AddEntityFrameworkStores<ApplicationIdentityDbContext>();

builder.Services.AddAuthentication(options =>
{
    options.DefaultScheme = JwtBearerDefaults.AuthenticationScheme;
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
```

Key point:

- Identity manages users/roles; JWT bearer middleware validates incoming tokens per request.

### 2) User registration flow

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
    ...
    AccessTokensDto accessTokens = _tokenProvider.Create(tokenRequest);
    return Ok(accessTokens);
}
```

Key point:

- Register endpoint creates both identity data and app user data, then returns tokens immediately.

### 3) JWT and refresh token generation

Source: `src/DevHabit.Api/Services/TokenProvider.cs`

```csharp
private string GenerateToken(TokenRequestDto tokenRequest)
{
    List<Claim> claims =
    [
        new(JwtRegisteredClaimNames.Sub, tokenRequest.UserId),   // Identity subject
        new(JwtRegisteredClaimNames.Email, tokenRequest.Email),   // User email
        .. tokenRequest.Roles.Select(role => new Claim(JwtCustomClaimNames.Role, role)),
    ];
    ...
    return handler.CreateToken(tokenDescriptor);
}
```

Source: `src/DevHabit.Api/Controllers/AuthController.cs` (`refresh`)

```csharp
[HttpPost("refresh")]
public async Task<IActionResult> Refresh(RefreshTokenDto refreshTokenDto, ...)
{
    RefreshToken? refreshToken = await _identityDbContext.RefreshTokens
        .Include(x => x.User)
        .FirstOrDefaultAsync(x => x.Token == refreshTokenDto.RefreshToken, cancellationToken);

    if (refreshToken is null || refreshToken.ExpiresAtUtc < DateTime.UtcNow)
    {
        return Unauthorized();
    }
    ...
    return Ok(accessTokens);
}
```

### 4) Owner authorization pattern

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

    context.HttpContext.Items[AuthConstants.UserId] = userId; // Owner context for controllers
    await next();
}
```

Key point:

- Token identity ID is mapped to domain user ID once, then reused in endpoint logic.

### 5) Role-based authorization

Source: `src/DevHabit.Api/Controllers/UsersController.cs`

```csharp
[Authorize(Roles = Roles.Member)]
public sealed class UsersController : ControllerBase
{
    [HttpGet("{id}")]
    [Authorize(Roles = Roles.Admin)]
    public async Task<IActionResult> GetUserById(string id, ...)
    {
        ...
        if (id != userId) return Forbid();
        ...
    }
}
```

Key point:

- Base role requirement can be tightened per endpoint.

## RBAC and ABAC in This Repository

- **RBAC (implemented):** yes. Roles `Admin` and `Member` are enforced through `[Authorize(Roles = ...)]`.
- **Owner-based access (implemented):** yes. `RequireUserId` + per-query `userId` filters.
- **ABAC (not explicitly implemented):** no dedicated policy/handler system (for example `IAuthorizationHandler` with custom requirements) exists in this repository snapshot.

## Gap Note: Advanced ABAC

Status: `Not implemented in this repository`  
Suggested implementation next step:

1. Define authorization requirements (for example "entry belongs to user and not archived").
2. Implement `AuthorizationHandler<TRequirement>`.
3. Register policies and use `[Authorize(Policy = "...")]` for granular checks.

## Simple Analogy

Authentication answers: "Who are you?"  
Authorization answers: "What are you allowed to do?"

Like a building:

- Badge validates identity (authentication).
- Floor permissions and room ownership rules decide access (authorization).

## Common Pitfalls

- Trusting client-supplied user IDs instead of server-derived identity.
- Encoding authorization logic only in UI, not API.
- Skipping refresh token storage/validation.
- Confusing role checks with ownership checks.

## Quick Exercise

1. Register and login to get a JWT.
2. Call a protected endpoint without token and with token; compare responses.
3. Create resources with user A, then try to access with user B to observe owner protection.

