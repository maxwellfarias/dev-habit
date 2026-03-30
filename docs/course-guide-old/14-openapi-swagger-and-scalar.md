# 14 - OpenAPI, Swagger, and Scalar

## Goal

Understand how DevHabit documents its API with OpenAPI, exposes interactive documentation UIs, and supports multiple API versions and authentication in docs.

## Concepts Covered

- OpenAPI support in .NET
- Swagger introduction for API documentation
- Rich API documentation metadata
- Multiple version documentation
- Authentication documentation in OpenAPI
- Scalar as alternative OpenAPI UI

## Code Walkthrough

### 1) Enabling Swagger and Scalar middleware

Source: `src/DevHabit.Api/Program.cs`

```csharp
app.UseSwagger();
app.UseSwaggerUI();

app.MapScalarApiReference();
```

Key point:

- OpenAPI JSON is generated and exposed through two explorer UIs.

### 2) Versioned OpenAPI docs

Source: `src/DevHabit.Api/Configurations/Swagger/ConfigureSwaggerGenOptions.cs`

```csharp
foreach (ApiVersionDescription description in apiVersionDescriptionProvider.ApiVersionDescriptions)
{
    OpenApiInfo openApiInfo = new()
    {
        Title = $"DevHabit Api v{description.ApiVersion}",
        Version = description.ApiVersion.ToString(),
    };

    options.SwaggerDoc(description.GroupName, openApiInfo);
}
```

Key point:

- Each API version gets its own OpenAPI document group.

### 3) Rich documentation from code comments and endpoint metadata

Source: `src/DevHabit.Api/Configurations/Swagger/ConfigureSwaggerGenOptions.cs`

```csharp
string xmlFile = $"{Assembly.GetExecutingAssembly().GetName().Name}.xml";
string xmlPath = Path.Combine(AppContext.BaseDirectory, xmlFile);
options.IncludeXmlComments(xmlPath);
```

Source: controllers (example pattern)

```csharp
[EndpointSummary("Create a new habit")]
[EndpointDescription("Creates a new habit with the provided details.")]
public async Task<ActionResult<HabitDto>> CreateHabit(...) { ... }
```

Key point:

- Summary/description attributes + XML comments improve generated API docs quality.

### 4) Documenting authentication in Swagger

Source: `src/DevHabit.Api/Configurations/Swagger/ConfigureSwaggerGenOptions.cs`

```csharp
options.AddSecurityDefinition("Bearer", new()
{
    Name = "Authorization",
    Description = "Introduce a valid token",
    In = ParameterLocation.Header,
    Type = SecuritySchemeType.Http,
    Scheme = JwtBearerDefaults.AuthenticationScheme,
    BearerFormat = "JWT",
});

options.AddSecurityRequirement(new()
{
    {
        new OpenApiSecurityScheme { Reference = new() { Id = "Bearer", Type = ReferenceType.SecurityScheme } },
        []
    }
});
```

Key point:

- Consumers can authenticate directly inside Swagger UI.

### 5) Swagger UI version endpoints

Source: `src/DevHabit.Api/Configurations/Swagger/ConfigureSwaggerUIOptions.cs`

```csharp
foreach (string groupName in descriptions)
{
    options.SwaggerEndpoint($"/swagger/{groupName}/swagger.json", groupName);
}
```

### 6) Scalar configuration

Source: `src/DevHabit.Api/Configurations/Scalar/ConfigureScalarOptions.cs`

```csharp
options.WithOpenApiRoutePattern("/swagger/{documentName}/swagger.json");
options.AddDocuments(descriptions); // Version groups
options.WithTitle("DevHabit Api - Scalar Docs");
```

## Documentation Endpoints

When running locally (default HTTPS profile):

- Swagger UI: `/swagger`
- Versioned OpenAPI JSON: `/swagger/{version}/swagger.json`
- Scalar UI: `/scalar`

## Simple Analogy

OpenAPI is the product manual, Swagger/Scalar are the interactive showrooms.

- Manual defines the contract.
- Showroom lets you try the product buttons live.

## Common Pitfalls

- Publishing docs without auth scheme details.
- Forgetting to document all API versions.
- Writing sparse endpoint descriptions.
- Treating docs as static text rather than contract source of truth.

## Quick Exercise

1. Open Swagger and inspect one endpoint with response metadata.
2. Authorize with Bearer token inside UI and call a protected endpoint.
3. Compare version groups shown in Swagger/Scalar.

