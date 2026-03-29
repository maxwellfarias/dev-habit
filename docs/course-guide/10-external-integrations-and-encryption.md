# 10 - External Integrations and Encryption

## Goal

Learn how DevHabit integrates with external APIs (GitHub), uses Refit as a typed HTTP client, and secures sensitive data through encryption at rest.

## Concepts Covered

- Integrating with external APIs
- Refit-based client generation
- GitHub integration flow
- Protecting sensitive data with encryption
- Client integration considerations (including course UI topics)

## Code Walkthrough

### 1) Typed external API contract with Refit

Source: `src/DevHabit.Api/Services/GitHub/IGitHubApi.cs`

```csharp
[Headers("Accept: application/vnd.github+json", "User-Agent: DevHabit/1.0")]
public interface IGitHubApi
{
    [Get("/user")]
    Task<ApiResponse<GitHubUserProfileDto>> GetUserProfileAsync(
        [Authorize(scheme: "Bearer")] string accessToken,
        CancellationToken cancellationToken = default);

    [Get("/users/{username}/events")]
    Task<ApiResponse<List<GitHubEventDto>>> GetUserEventsAsync(
        string username,
        [Authorize(scheme: "Bearer")] string accessToken,
        int page = 1,
        [AliasAs("per_page")] int perPage = 100,
        CancellationToken cancellationToken = default);
}
```

Key point:

- Refit turns interface methods into HTTP calls, reducing boilerplate.

### 2) Refit client registration

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddRefitClient<IGitHubApi>(new()
{
    ContentSerializer = new NewtonsoftJsonContentSerializer(new()
    {
        ContractResolver = new DefaultContractResolver
        {
            NamingStrategy = new SnakeCaseNamingStrategy(),
        },
    }),
})
.ConfigureHttpClient(client =>
{
    client.BaseAddress = new(builder.Configuration.GetValue<string>("GitHub:BaseUrl")!);
});
```

Key point:

- Serializer strategy is aligned with GitHub payload naming style.

### 3) Integration service wrapper

Source: `src/DevHabit.Api/Services/GitHub/RefitGitHubService.cs`

```csharp
public async Task<GitHubUserProfileDto?> GetUserProfileAsync(string accessToken, CancellationToken cancellationToken = default)
{
    ApiResponse<GitHubUserProfileDto> response = await gitHubApi.GetUserProfileAsync(accessToken, cancellationToken);

    if (!response.IsSuccessStatusCode)
    {
        logger.LogWarning("Failed to get GitHub user profile. Status code: {StatusCode}", response.StatusCode);
        return null;
    }

    return response.Content;
}
```

Key point:

- Wrapping external calls centralizes error handling and response normalization.

### 4) Encrypting external access tokens

Source: `src/DevHabit.Api/Services/GitHub/GitHubAccessTokenService.cs`

```csharp
public async Task StoreAsync(string userId, StoreGithubAccessTokenDto accessTokenDto, CancellationToken cancellationToken = default)
{
    string encryptedToken = encryptionService.Encrypt(accessTokenDto.AccessToken);
    ...
    existingAccessToken.Token = encryptedToken;
    ...
}

public async Task<string?> GetAsync(string userId, CancellationToken cancellationToken = default)
{
    GitHubAccessToken? gitHubAccessToken = await GetAccessTokenAsync(userId, cancellationToken);
    if (gitHubAccessToken?.Token is null) return null;
    return encryptionService.Decrypt(gitHubAccessToken.Token);
}
```

Source: `src/DevHabit.Api/Services/EncryptionService.cs`

```csharp
using Aes aes = Aes.Create();
aes.Mode = CipherMode.CBC;
aes.Padding = PaddingMode.PKCS7;
aes.Key = _key;
...
return Convert.ToBase64String(memoryStream.ToArray()); // Persist encrypted output
```

Key point:

- Access token is encrypted before storage and decrypted only when needed.

### 5) API surface for GitHub integration

Source: `src/DevHabit.Api/Controllers/GitHubController.cs`

```csharp
[HttpGet("profile")]
public async Task<IActionResult> GetUserProfile(...) { ... }

[HttpGet("events")]
public async Task<IActionResult> GetUserEvents(...) { ... }

[HttpPut("personal-access-token")]
public async Task<IActionResult> StoreAccessToken(...) { ... }

[HttpDelete("personal-access-token")]
public async Task<IActionResult> RevokeAccessToken(...) { ... }
```

## Course UI Integration Topics and Repository Status

- React client application: `Not implemented in this repository` (no React app under `src`).
- HATEOAS driving client behavior: `Implemented in API`, client-side consumption is conceptual in this repo.
- Batch resource creation: `Implemented` via `POST /api/entries/batch`.
- OpenAPI and HTTP client generation: `Implemented for API docs`; client-side generated SDK usage is conceptual in this repo.

## Gap Note: React Client Module

Status: `Not implemented in this repository`  
Suggested next step:

1. Create a React app under `src/DevHabit.Web`.
2. Generate typed client from OpenAPI spec.
3. Use HATEOAS links from API responses to drive available UI actions dynamically.

## Simple Analogy

External API integration is like using a courier partner:

- Your app creates shipping requests (HTTP calls).
- Courier has its own contract and error rules.
- You keep partner credentials locked in a safe (encryption), not on sticky notes.

## Common Pitfalls

- Storing third-party tokens in plain text.
- Spreading external API call logic across controllers.
- Ignoring HTTP failure handling for upstream services.
- Hardcoding external URLs and headers in many places.

## Quick Exercise

1. Store a GitHub token through `PUT /api/github/personal-access-token`.
2. Fetch profile with `GET /api/github/profile`.
3. Revoke token and confirm profile endpoint returns `404`.
4. Trace code path: controller -> access token service -> encryption service -> Refit client.

