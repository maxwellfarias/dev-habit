# 10 - Testing REST APIs and CI/CD

## Learning Goals

By the end of this chapter, you should understand:
- How the DevHabit test strategy is structured
- What is tested at unit, integration, and functional levels
- How external services are mocked using WireMock
- How tests are executed automatically in CI/CD

## Test Projects Overview

The repository uses three test layers:
- `test/DevHabit.UnitTests`
- `test/DevHabit.IntegrationTests`
- `test/DevHabit.FunctionalTests`

### Snippet 1: Test Project Dependencies (Integration)

Source: `test/DevHabit.IntegrationTests/DevHabit.IntegrationTests.csproj`

```xml
<ItemGroup>
  <PackageReference Include="Microsoft.AspNetCore.Mvc.Testing" />
  <PackageReference Include="Testcontainers.PostgreSql" />
  <PackageReference Include="WireMock.Net" />
  <PackageReference Include="xunit" />
</ItemGroup>
```

Interpretation:
- Integration tests run the real app host in-memory (`WebApplicationFactory`).
- PostgreSQL runs in disposable containers.
- External HTTP dependencies can be mocked.

## Unit Tests (Fast and Focused)

### Snippet 2: Token Provider Unit Test

Source: `test/DevHabit.UnitTests/Services/TokenProviderTests.cs`

```csharp
[Fact]
public void Create_ShouldGenerateValidAccessToken()
{
    TokenRequestDto dto = new()
    {
        UserId = User.CreateNewId(),
        Email = "test@example.com",
        Roles = [Roles.Member],
    };

    AccessTokensDto accessTokensDto = _sut.Create(dto);

    ClaimsPrincipal claimsPrincipal = handler.ValidateToken(
        accessTokensDto.AccessToken,
        validationParameters,
        out SecurityToken validatedToken);

    Assert.NotNull(validatedToken);
    Assert.Equal(dto.UserId, claimsPrincipal.FindFirstValue(JwtRegisteredClaimNames.Sub));
}
```

Why this is unit-level:
- No HTTP server.
- No real database.
- Focus on one service behavior.

## Integration Tests (API + Real Infrastructure)

### Snippet 3: Testcontainers + App Factory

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
    builder.UseSetting("GitHub:BaseUrl", _gitHubApiServer.Url);
}
```

### Snippet 4: Cross-Cutting Integration Validation

Source: `test/DevHabit.IntegrationTests/Tests/CrossCuttingTests.cs`

```csharp
[Theory]
[MemberData(nameof(ProtectedEndpoints))]
public async Task Endpoints_ShouldRequireAuthentication(string endpoint)
{
    HttpClient client = CreateClient();

    HttpResponseMessage response = await client.GetAsync(new Uri(endpoint, UriKind.Relative));

    Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    Assert.Equal("Bearer", response.Headers.WwwAuthenticate.First().Scheme);
}
```

What integration tests verify:
- Route behavior
- Validation and status codes
- Auth middleware
- Database interaction
- API contract shape

## Mocking External Services with WireMock

### Snippet 5: Mock GitHub API Endpoint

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

Why this matters:
- Test reliability without calling real GitHub in test runs.

## Functional Tests (End-to-End Flows)

### Snippet 6: Full User Journey

Source: `test/DevHabit.FunctionalTests/Tests/HabitEntryFlowTests.cs`

```csharp
// Step 1: Register
HttpResponseMessage registerResponse = await client.PostAsJsonAsync(Routes.AuthRoutes.Register, registerUserDto);

// Step 2: Login
HttpResponseMessage loginResponse = await client.PostAsJsonAsync(Routes.AuthRoutes.Login, loginUserDto);

// Step 3: Create habit
HttpResponseMessage createHabitResponse = await client.PostAsJsonAsync(Routes.HabitRoutes.Create, createHabitDto);

// Step 4/5: Create entries
HttpResponseMessage createFirstEntryResponse = await client.PostAsJsonAsync(Routes.EntryRoutes.Create, createFirstEntryDto);
HttpResponseMessage createSecondEntryResponse = await client.PostAsJsonAsync(Routes.EntryRoutes.Create, createSecondEntryDto);

// Step 6/7: Validate list and stats
HttpResponseMessage getEntriesResponse = await client.GetAsync(new Uri($"{Routes.EntryRoutes.GetAll}?habit_id={createdHabit.Id}", UriKind.Relative));
HttpResponseMessage getStatsResponse = await client.GetAsync(new Uri(Routes.EntryRoutes.Stats, UriKind.Relative));
```

Functional perspective:
- Simulates realistic API usage sequence.

## CI/CD Pipeline Automation

### Snippet 7: Build, Test, Publish in GitHub Actions

Source: `.github/workflows/pipeline.yml`

```yaml
- name: Restore
  run: dotnet restore DevHabit.slnx

- name: Build
  run: dotnet build DevHabit.slnx -c Release --no-restore --nologo

- name: Test
  run: dotnet test DevHabit.slnx -c Release --no-restore --no-build --nologo --verbosity quiet

- name: Publish
  run: dotnet publish src/DevHabit.Api -c Release --no-restore --no-build --nologo -p:PublishDir=publish
```

### Snippet 8: Migration Bundles in Pipeline

Source: `.github/workflows/pipeline.yml`

```yaml
- name: Create migration bundles
  run: |
    dotnet ef migrations bundle --project src/DevHabit.Api --context ApplicationDbContext --output app-bundle
    dotnet ef migrations bundle --project src/DevHabit.Api --context ApplicationIdentityDbContext --output identity-bundle

- name: Apply app migrations
  run: ./app-bundle --connection "${{ secrets.DATABASE_CONNECTION_STRING }}"
```

## Coverage Reports

Coverage helper scripts are included:
- `scripts/coverage.sh`
- `scripts/coverage.ps1`

They run tests with Coverlet and generate HTML reports via ReportGenerator.

## Simple Analogy

Testing layers are like health checks for a building:
- Unit tests check individual components.
- Integration tests check floors and plumbing together.
- Functional tests check the whole building experience from front door to exit.

## Common Pitfalls

- Overusing integration tests for pure logic that should be unit-tested.
- Calling real external APIs in test runs.
- Running functional tests without isolated test data cleanup.
- Treating CI as optional instead of the default quality gate.

## Practical Exercises

1. Run one unit, one integration, and one functional test class and compare runtime and scope.
2. Break one validation rule intentionally and observe which test layers fail.
3. Generate coverage report and identify one untested area.

## Next Chapter

Continue with [11 - Documenting REST APIs: OpenAPI, Swagger, Scalar](./11-documenting-rest-apis-openapi-swagger-scalar.md).
