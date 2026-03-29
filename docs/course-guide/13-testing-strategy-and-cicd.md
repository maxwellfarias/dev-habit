# 13 - Testing Strategy and CI/CD

## Goal

Understand the full testing pyramid used in DevHabit and how automated checks run in CI/CD.

## Concepts Covered

- Unit testing and REST APIs
- Unit testing complete picture
- Integration testing REST APIs
- External service testing with WireMock
- Integration testing complete picture
- Functional end-to-end testing
- Automated testing in CI/CD pipelines

## Code Walkthrough

### 1) Unit tests for focused logic

Source: `test/DevHabit.UnitTests/Services/TokenProviderTests.cs`

```csharp
[Fact]
public void Create_ShouldGenerateValidAccessToken()
{
    AccessTokensDto accessTokensDto = _sut.Create(dto);

    ClaimsPrincipal claimsPrincipal = handler.ValidateToken(
        accessTokensDto.AccessToken,
        validationParameters,
        out SecurityToken validatedToken);

    Assert.NotNull(validatedToken);
    Assert.Equal(dto.UserId, claimsPrincipal.FindFirstValue(JwtRegisteredClaimNames.Sub));
}
```

Key point:

- Unit tests isolate logic (token generation) without full HTTP or database flows.

### 2) Integration test infrastructure with real PostgreSQL

Source: `test/DevHabit.IntegrationTests/Infrastructure/DevHabitWebAppFactory.cs`

```csharp
private readonly PostgreSqlContainer _postgreSqlContainer = new PostgreSqlBuilder()
    .WithImage("postgres:17.5-alpine3.21")
    .WithDatabase("devhabit")
    .WithUsername("postgres")
    .WithPassword("postgres")
    .Build();

protected override void ConfigureWebHost(IWebHostBuilder builder)
{
    builder.UseSetting("ConnectionStrings:Database", _postgreSqlContainer.GetConnectionString());
    builder.UseSetting("Encryption:Key", Convert.ToBase64String(RandomNumberGenerator.GetBytes(32)));
}
```

Key point:

- Integration tests use realistic infrastructure via Testcontainers.

### 3) Mocking external APIs with WireMock

Source: `test/DevHabit.IntegrationTests/Services/GitHubApiServer.cs`

```csharp
var request = Request.Create()
    .WithPath("/user")
    .WithHeader("Authorization", $"Bearer {GitHubConstants.ValidGitHubAccessToken}")
    .UsingGet();

var response = Response.Create()
    .WithBody(userResponse)
    .WithHeader("Content-Type", MediaTypeNames.Application.Json)
    .WithStatusCode(StatusCodes.Status200OK);

_server.Given(request).RespondWith(response);
```

Key point:

- External dependency behavior is deterministic in tests.

### 4) Functional tests for end-to-end flows

Source: `test/DevHabit.FunctionalTests/Tests/HabitEntryFlowTests.cs`

```csharp
[Fact]
public async Task CompleteHabitEntryFlow_ShouldSucceed()
{
    // Register -> Login -> Create Habit -> Create Entries -> Check Stats
    ...
    Assert.Equal(2, stats.TotalEntries);
}
```

Key point:

- Functional tests validate user journeys across many endpoints, not isolated units.

### 5) Cross-cutting integration assertions

Source: `test/DevHabit.IntegrationTests/Tests/CrossCuttingTests.cs`

```csharp
[Theory]
[MemberData(nameof(ProtectedEndpoints))]
public async Task Endpoints_ShouldRequireAuthentication(string endpoint)
{
    HttpResponseMessage response = await client.GetAsync(new Uri(endpoint, UriKind.Relative));
    Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
}
```

Key point:

- Security and contract-wide behaviors are tested centrally.

### 6) CI pipeline test automation

Source: `.github/workflows/pipeline.yml`

```yaml
- name: Restore
  run: dotnet restore DevHabit.slnx

- name: Build
  run: dotnet build DevHabit.slnx -c Release --no-restore --nologo

- name: Test
  run: dotnet test DevHabit.slnx -c Release --no-restore --no-build --nologo --verbosity quiet
```

Key point:

- Every push to `main` runs automated build and test gates before deployment.

## The Complete Picture (How Layers Complement Each Other)

- Unit tests: fast feedback for pure logic and validators.
- Integration tests: API + real DB + framework behavior.
- Functional tests: complete business scenarios.
- CI: enforces that all layers pass before release.

## Simple Analogy

Testing layers are like airport checks:

- Unit tests: bag scanner for each item.
- Integration tests: passenger + bag + system check together.
- Functional tests: full travel route from check-in to gate.
- CI/CD: automated gate control before flight departure.

## Common Pitfalls

- Relying only on unit tests for API projects.
- Hitting real third-party APIs in test pipelines.
- Not cleaning test data between runs.
- Skipping auth and error-path tests.

## Quick Exercise

1. Run only unit tests, then integration tests, then functional tests.
2. Pick one endpoint (`POST /api/entries`) and map its test coverage across all layers.
3. Open pipeline workflow and identify where failures would block deployment.

