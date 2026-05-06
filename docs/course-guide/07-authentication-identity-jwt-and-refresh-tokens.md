# 07 - Authentication, Identity, JWT, and Refresh Tokens

## Goal

Understand how `DevHabit` authenticates users and keeps sessions usable across multiple requests by using:

- ASP.NET Core Identity
- JWT access tokens
- refresh tokens
- a separate user resource in the application domain

By the end of this module, you should be able to explain how a brand-new user goes from registration to authenticated API calls.

## Course Topics Covered

- Authentication in REST APIs
- Adding the users resource
- Introducing ASP.NET Core Identity
- Implementing user registration
- Token based authentication, JWT
- Supporting refresh tokens

Note:

- authorization details such as owner checks and role-based access are covered in the next batch

## Where This Appears In The Repository

The most useful files for this chapter are:

- `src/DevHabit.Api/DependencyInjection.cs`
- `src/DevHabit.Api/Controllers/AuthController.cs`
- `src/DevHabit.Api/Controllers/UsersController.cs`
- `src/DevHabit.Api/Database/ApplicationIdentityDbContext.cs`
- `src/DevHabit.Api/Entities/User.cs`
- `src/DevHabit.Api/Entities/RefreshToken.cs`
- `src/DevHabit.Api/Dtos/Auth/RegisterUserDto.cs`
- `src/DevHabit.Api/Dtos/Auth/RegisterUserDtoValidator.cs`
- `src/DevHabit.Api/Dtos/Auth/LoginUserDto.cs`
- `src/DevHabit.Api/Dtos/Auth/LoginUserDtoValidator.cs`
- `src/DevHabit.Api/Dtos/Auth/RefreshTokenDto.cs`
- `src/DevHabit.Api/Dtos/Auth/RefreshTokenDtoValidator.cs`
- `src/DevHabit.Api/Dtos/Auth/AccessTokensDto.cs`
- `src/DevHabit.Api/Dtos/Auth/TokenRequestDto.cs`
- `src/DevHabit.Api/Dtos/Users/UserMappings.cs`
- `src/DevHabit.Api/Services/TokenProvider.cs`
- `src/DevHabit.Api/Configurations/JwtAuthOptions.cs`
- `src/DevHabit.Api/Common/Auth/JwtCustomClaimNames.cs`
- `src/DevHabit.Api/Extensions/ClaimsPrincipalExtensions.cs`
- `src/DevHabit.Api/Requests/auth.http`
- `src/DevHabit.Api/Requests/users.http`
- `test/DevHabit.IntegrationTests/Tests/AuthController/RegisterAuthControllerTests.cs`
- `test/DevHabit.IntegrationTests/Tests/AuthController/LoginAuthControllerTests.cs`
- `test/DevHabit.IntegrationTests/Tests/AuthController/RefreshAuthControllerTests.cs`
- `test/DevHabit.IntegrationTests/Tests/UsersController/GetCurrentUsersControllerTests.cs`
- `test/DevHabit.UnitTests/Services/TokenProviderTests.cs`

## Authentication In A REST API

Authentication answers one question:

> Who is making this request?

In `DevHabit`, the answer is usually carried by a JWT access token sent in the `Authorization` header:

```http
Authorization: Bearer <access-token>
```

Simple analogy:

- registration creates your account
- login gives you a badge
- the badge is shown on future requests

## The Project Uses ASP.NET Core Identity

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddIdentity<IdentityUser, IdentityRole>()
    .AddEntityFrameworkStores<ApplicationIdentityDbContext>();
```

What this code does:

- enables ASP.NET Core Identity
- uses the `ApplicationIdentityDbContext` as the storage layer for users and roles

Why it matters:

- the project does not reinvent password hashing and identity storage from scratch
- Identity provides standard building blocks for user management

Course concept this teaches:

- mature frameworks often handle common security infrastructure better than ad-hoc custom code

## JWT Authentication Is Configured Explicitly

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.Configure<JwtAuthOptions>(builder.Configuration.GetSection("Jwt"));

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
```

What this code does:

- configures the API to expect bearer tokens
- validates issuer, audience, and signing key
- tells the framework which claim should represent email and role

Why it matters:

- tokens are only useful if the server validates them correctly

Course concept this teaches:

- authentication is not just “issue token”; it is also “validate token on every protected request”

## JWT Configuration Lives In A Dedicated Options Class

Source: `src/DevHabit.Api/Configurations/JwtAuthOptions.cs`

```csharp
public sealed class JwtAuthOptions
{
    public required string Key { get; init; }
    public required string Issuer { get; init; }
    public required string Audience { get; init; }
    public int ExpirationInMinutes { get; init; }
    public int RefreshTokenExpirationInDays { get; init; }
}
```

What this code does:

- groups JWT settings into one strongly typed configuration object

Why it matters:

- token behavior becomes easier to configure and reason about

## The Project Has Two User Concepts

This is an important beginner point.

`DevHabit` uses:

1. `IdentityUser`
   This is the framework-managed authentication user.
2. `User`
   This is the application’s own domain user resource.

Source: `src/DevHabit.Api/Entities/User.cs`

```csharp
public sealed class User
{
    public required string Id { get; set; }
    public string? IdentityId { get; set; }
    public required string Email { get; set; }
    public required string Name { get; set; }
    public DateTime CreatedAtUtc { get; set; }
}
```

Source: `src/DevHabit.Api/Dtos/Users/UserMappings.cs`

```csharp
public static User ToEntity(this RegisterUserDto dto)
{
    return new()
    {
        Id = User.CreateNewId(),
        Name = dto.Name,
        Email = dto.Email,
        CreatedAtUtc = DateTime.UtcNow,
    };
}
```

What this means:

- Identity handles authentication concerns
- the domain `User` entity handles application-level user information

Why it matters:

- the API is separating framework identity concerns from domain modeling concerns

## The Users Resource Exists In The API

Source: `src/DevHabit.Api/Controllers/UsersController.cs`

```csharp
[Route("api/users")]
[Authorize(Roles = Roles.Member)]
[RequireUserId]
public sealed class UsersController(...) : ControllerBase
{
    [HttpGet("me")]
    public async Task<IActionResult> GetCurrentUser(
        AcceptHeaderDto acceptHeaderDto,
        CancellationToken cancellationToken)
    {
        ...
    }

    [HttpPut("me/profile")]
    public async Task<IActionResult> UpdateProfile(...)
    {
        ...
    }
}
```

What this code does:

- exposes a user resource for the currently authenticated person
- lets the client read or update user profile information

Why it matters:

- authentication is not only about tokens
- the API also models the current user as a resource

### Real Request Example

Source: `src/DevHabit.Api/Requests/users.http`

```http
### Get Current User
GET {{devHabitApiHostAddress}}/api/users/me
Authorization: Bearer {{token}}
Accept: application/json
```

### Real Test Example

Source: `test/DevHabit.IntegrationTests/Tests/UsersController/GetCurrentUsersControllerTests.cs`

```csharp
HttpResponseMessage response = await client.GetAsync(new Uri(EndpointRoute, UriKind.Relative));

Assert.Equal(HttpStatusCode.OK, response.StatusCode);
```

What this test proves:

- authenticated users can reach their own user resource

## Registration Creates Identity Data And Domain Data

Source: `src/DevHabit.Api/Controllers/AuthController.cs`

```csharp
[HttpPost("register")]
public async Task<IActionResult> Register(
    RegisterUserDto registerUserDto,
    IValidator<RegisterUserDto> validator,
    DevHabitMetrics devHabitMetrics,
    CancellationToken cancellationToken)
{
    await validator.ValidateAndThrowAsync(registerUserDto, cancellationToken);

    bool emailIsTaken = await _userManager.FindByEmailAsync(registerUserDto.Email) is not null;
    bool usernameIsTaken = await _userManager.FindByNameAsync(registerUserDto.Name) is not null;

    using IDbContextTransaction transaction = await _identityDbContext.Database.BeginTransactionAsync(cancellationToken);

    IdentityUser identityUser = new()
    {
        UserName = registerUserDto.Name,
        Email = registerUserDto.Email,
    };

    IdentityResult createUserResult = await _userManager.CreateAsync(identityUser, registerUserDto.Password);
    await _userManager.AddToRoleAsync(identityUser, Roles.Member);

    User user = registerUserDto.ToEntity();
    user.IdentityId = identityUser.Id;

    _appDbContext.Users.Add(user);
    await _appDbContext.SaveChangesAsync(cancellationToken);
    ...
}
```

What this code does:

- validates the registration DTO
- checks for duplicate email and username
- creates the Identity user
- assigns the `Member` role
- creates the application-domain user
- links the domain user to the Identity user

Why it matters:

- registration is doing more than inserting one row
- it is coordinating two related persistence models

Course concept this teaches:

- authentication systems often involve both framework-managed identity data and application-specific user data

## The Registration DTO Has Its Own Validation Rules

Source: `src/DevHabit.Api/Dtos/Auth/RegisterUserDtoValidator.cs`

```csharp
public sealed class RegisterUserDtoValidator : AbstractValidator<RegisterUserDto>
{
    public RegisterUserDtoValidator()
    {
        RuleFor(x => x.Name)
            .NotEmpty()
            .WithMessage("Name must not be empty");

        RuleFor(x => x.Email)
            .NotEmpty()
            .EmailAddress()
            .WithMessage("Must be a valid email address");

        RuleFor(x => x.ConfirmationPassword)
            .Equal(x => x.Password)
            .WithMessage("Passwords do not match");
    }
}
```

What this code does:

- ensures the request shape is valid before registration logic runs

### Real Registration Request

Source: `src/DevHabit.Api/Requests/auth.http`

```http
### Register a User
POST {{devHabitApiHostAddress}}/api/auth/register
Accept: application/json
Content-Type: application/json

{
  "name": "TestUser",
  "email": "test@mail.com",
  "password": "Az123456!",
  "confirmationPassword": "Az123456!"
}
```

### Real Registration Test

Source: `test/DevHabit.IntegrationTests/Tests/AuthController/RegisterAuthControllerTests.cs`

```csharp
HttpResponseMessage response = await client.PostAsJsonAsync(EndpointRoute, dto);

Assert.Equal(HttpStatusCode.OK, response.StatusCode);

AccessTokensDto? accessTokensDto = await response.Content.ReadFromJsonAsync<AccessTokensDto>();
Assert.NotNull(accessTokensDto);
Assert.NotEmpty(accessTokensDto.AccessToken);
Assert.NotEmpty(accessTokensDto.RefreshToken);
```

What this test proves:

- successful registration returns tokens immediately

## Login Verifies Credentials And Issues New Tokens

Source: `src/DevHabit.Api/Controllers/AuthController.cs`

```csharp
[HttpPost("login")]
public async Task<IActionResult> Login(
    LoginUserDto loginUserDto,
    IValidator<LoginUserDto> validator,
    CancellationToken cancellationToken)
{
    await validator.ValidateAndThrowAsync(loginUserDto, cancellationToken);

    IdentityUser? identityUser = await _userManager.FindByEmailAsync(loginUserDto.Email);

    if (identityUser is null || !await _userManager.CheckPasswordAsync(identityUser, loginUserDto.Password))
    {
        return Unauthorized();
    }

    IList<string> roles = await _userManager.GetRolesAsync(identityUser);

    TokenRequestDto tokenRequest = new()
    {
        UserId = identityUser.Id,
        Email = identityUser.Email!,
        Roles = [.. roles],
    };

    AccessTokensDto accessTokens = _tokenProvider.Create(tokenRequest);
    ...
    return Ok(accessTokens);
}
```

What this code does:

- validates the login DTO
- finds the identity user by email
- checks the password
- loads roles
- generates a new access token and refresh token

Why it matters:

- login does not “create a session on the server”
- instead, it returns credentials the client can send on future requests

### Real Login Request

Source: `src/DevHabit.Api/Requests/auth.http`

```http
### Login a User
POST {{devHabitApiHostAddress}}/api/auth/login
Accept: application/json
Content-Type: application/json

{
  "email": "test@mail.com",
  "password": "Az123456!"
}
```

### Real Login Test

Source: `test/DevHabit.IntegrationTests/Tests/AuthController/LoginAuthControllerTests.cs`

```csharp
HttpResponseMessage response = await client.PostAsJsonAsync(EndpointRoute, dto);

Assert.Equal(HttpStatusCode.OK, response.StatusCode);

AccessTokensDto? tokens = await response.Content.ReadFromJsonAsync<AccessTokensDto>();
Assert.NotEmpty(tokens.AccessToken);
Assert.NotEmpty(tokens.RefreshToken);
```

## Token Generation Happens In A Dedicated Service

Source: `src/DevHabit.Api/Services/TokenProvider.cs`

```csharp
public AccessTokensDto Create(TokenRequestDto tokenRequest)
{
    return new(GenerateToken(tokenRequest), GenerateRefreshToken());
}
```

Source: `src/DevHabit.Api/Dtos/Auth/TokenRequestDto.cs`

```csharp
public sealed record TokenRequestDto
{
    public required string UserId { get; init; }
    public required string Email { get; init; }
    public required IEnumerable<string> Roles { get; init; }
}
```

What this code does:

- takes the identity ID, email, and roles
- returns both token types in one response object

Why it matters:

- controllers do not need to know the low-level details of token creation

## What The JWT Access Token Contains

Source: `src/DevHabit.Api/Services/TokenProvider.cs`

```csharp
List<Claim> claims =
[
    new(JwtRegisteredClaimNames.Sub, tokenRequest.UserId),
    new(JwtRegisteredClaimNames.Email, tokenRequest.Email),
    .. tokenRequest.Roles.Select(role => new Claim(JwtCustomClaimNames.Role, role)),
];
```

Source: `src/DevHabit.Api/Common/Auth/JwtCustomClaimNames.cs`

```csharp
public const string Role = "role";
```

What this code does:

- stores the identity user ID in the `sub` claim
- stores the email in the `email` claim
- stores each role using the custom `role` claim name

Why it matters:

- later requests can identify the caller without re-sending email and password

## The Access Token Is Signed And Expiring

Source: `src/DevHabit.Api/Services/TokenProvider.cs`

```csharp
SecurityTokenDescriptor tokenDescriptor = new()
{
    Issuer = _jwtAuthOptions.Issuer,
    Audience = _jwtAuthOptions.Audience,
    Subject = new ClaimsIdentity(claims),
    SigningCredentials = signingCredentials,
    Expires = DateTime.UtcNow.AddMinutes(_jwtAuthOptions.ExpirationInMinutes),
};
```

What this code does:

- signs the token
- limits its lifetime

Why it matters:

- short-lived access tokens are safer than long-lived ones

### Real Unit Test Evidence

Source: `test/DevHabit.UnitTests/Services/TokenProviderTests.cs`

```csharp
ClaimsPrincipal claimsPrincipal = handler.ValidateToken(
    accessTokensDto.AccessToken,
    validationParameters,
    out SecurityToken validatedToken);

Assert.Equal(dto.UserId, claimsPrincipal.FindFirstValue(JwtRegisteredClaimNames.Sub));
Assert.Equal(dto.Email, claimsPrincipal.FindFirstValue(JwtRegisteredClaimNames.Email));
Assert.Contains(claimsPrincipal.FindAll(JwtCustomClaimNames.Role), claim => claim.Value == Roles.Member);
```

What this test proves:

- the generated JWT is valid
- the expected claims are really present

## Refresh Tokens Extend The Session Without Re-Sending Passwords

The access token is short-lived.  
The refresh token lets the client request a new access token later.

Source: `src/DevHabit.Api/Entities/RefreshToken.cs`

```csharp
public sealed class RefreshToken
{
    public Guid Id { get; set; }
    public required string UserId { get; set; }
    public required string Token { get; set; }
    public DateTime ExpiresAtUtc { get; set; }
    public IdentityUser User { get; set; } = null!;
}
```

What this code does:

- stores refresh tokens in persistence instead of treating them as throwaway strings

Why it matters:

- the server can validate whether the refresh token still exists and is still valid

## Refresh Token Generation

Source: `src/DevHabit.Api/Services/TokenProvider.cs`

```csharp
private static string GenerateRefreshToken()
{
    byte[] guidBytes = Encoding.UTF8.GetBytes(Guid.CreateVersion7().ToString());
    byte[] randomBytes = RandomNumberGenerator.GetBytes(32);
    return Convert.ToBase64String([.. guidBytes, .. randomBytes]);
}
```

What this code does:

- creates a high-entropy, base64-encoded token

Why it matters:

- refresh tokens should be hard to guess

### Unit Test Evidence

Source: `test/DevHabit.UnitTests/Services/TokenProviderTests.cs`

```csharp
AccessTokensDto accessTokensDto1 = _sut.Create(dto);
AccessTokensDto accessTokensDto2 = _sut.Create(dto);

Assert.NotEqual(accessTokensDto1.RefreshToken, accessTokensDto2.RefreshToken);
```

What this test proves:

- refresh tokens are unique between calls

## Refresh Endpoint

Source: `src/DevHabit.Api/Controllers/AuthController.cs`

```csharp
[HttpPost("refresh")]
public async Task<IActionResult> Refresh(
    RefreshTokenDto refreshTokenDto,
    IValidator<RefreshTokenDto> validator,
    CancellationToken cancellationToken)
{
    await validator.ValidateAndThrowAsync(refreshTokenDto, cancellationToken);

    RefreshToken? refreshToken = await _identityDbContext.RefreshTokens
        .Include(x => x.User)
        .FirstOrDefaultAsync(x => x.Token == refreshTokenDto.RefreshToken, cancellationToken);

    if (refreshToken is null || refreshToken.ExpiresAtUtc < DateTime.UtcNow)
    {
        return Unauthorized();
    }

    IList<string> roles = await _userManager.GetRolesAsync(refreshToken.User);

    TokenRequestDto tokenRequest = new()
    {
        UserId = refreshToken.UserId,
        Email = refreshToken.User.Email!,
        Roles = [.. roles],
    };

    AccessTokensDto accessTokens = _tokenProvider.Create(tokenRequest);

    refreshToken.Token = accessTokens.RefreshToken;
    refreshToken.ExpiresAtUtc = DateTime.UtcNow.AddMinutes(_jwtAuthOptions.RefreshTokenExpirationInDays);

    await _identityDbContext.SaveChangesAsync(cancellationToken);

    return Ok(accessTokens);
}
```

What this code does:

- validates the submitted refresh token
- looks it up in the database
- rejects missing or expired tokens
- generates new access and refresh tokens
- rotates the stored refresh token value

Why it matters:

- the client can stay authenticated without logging in again immediately

Important note:

- the code currently updates `ExpiresAtUtc` with `AddMinutes(_jwtAuthOptions.RefreshTokenExpirationInDays)`
- based on the property name, this looks like it was probably intended to use days instead of minutes
- the chapter should describe the code as it exists and avoid silently “fixing” that detail in the explanation

### Real Refresh Request

Source: `src/DevHabit.Api/Requests/auth.http`

```http
### Refresh a User Tokens
POST {{devHabitApiHostAddress}}/api/auth/refresh
Accept: application/json
Content-Type: application/json

{
  "refreshToken": ""
}
```

### Real Refresh Test

Source: `test/DevHabit.IntegrationTests/Tests/AuthController/RefreshAuthControllerTests.cs`

```csharp
RefreshTokenDto dto = new(initialTokens.RefreshToken);

HttpResponseMessage response = await client.PostAsJsonAsync(EndpointRoute, dto);

Assert.Equal(HttpStatusCode.OK, response.StatusCode);
```

What this test proves:

- valid refresh tokens can be exchanged for new credentials

## Protected Endpoints Expect Authentication

Source: `test/DevHabit.IntegrationTests/Tests/CrossCuttingTests.cs`

```csharp
HttpResponseMessage response = await client.GetAsync(new Uri(endpoint, UriKind.Relative));

Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
Assert.Equal("Bearer", response.Headers.WwwAuthenticate.First().Scheme);
```

What this test proves:

- protected endpoints reject unauthenticated requests
- the API clearly signals that it expects bearer authentication

## From JWT Claims To Current User Context

Source: `src/DevHabit.Api/Extensions/ClaimsPrincipalExtensions.cs`

```csharp
public static string? GetIdentityId(this ClaimsPrincipal? claimsPrincipal)
{
    string? identityId = claimsPrincipal?.FindFirstValue(JwtRegisteredClaimNames.Sub);
    return identityId;
}
```

What this code does:

- reads the identity user ID back from the JWT `sub` claim

Why it matters:

- later modules will build on this to explain owner-based authorization and domain-user resolution

## Common Mistakes

- Thinking JWT authentication means the server stops validating anything
- Forgetting that registration creates both identity data and domain user data
- Treating refresh tokens as if they were the same as access tokens
- Sending email and password on every request instead of using bearer tokens
- Mixing up authentication questions (“who are you?”) with authorization questions (“what are you allowed to do?”)

## Exercises

1. Trace the registration flow from `RegisterUserDto` to `IdentityUser` and then to the domain `User` entity.
2. Open `TokenProvider.Create(...)` and list every claim added to the JWT.
3. Read `LoginAuthControllerTests` and identify which assertions prove that login returns both token types.
4. Read `RefreshAuthControllerTests` and explain how the refresh endpoint differs from login.
5. Register a user, log in, call `GET /api/users/me`, and then try the same request without the bearer token.

## Summary

`DevHabit` handles authentication through a layered flow:

- ASP.NET Core Identity stores authentication users and roles
- the API also stores a domain-level `User` resource
- registration creates both kinds of user data
- login issues JWT access tokens and refresh tokens
- refresh tokens let the client obtain new credentials later
- protected endpoints require the bearer token on future requests

The next module will build on this foundation by focusing on authorization: ownership checks, roles, and access control rules.
