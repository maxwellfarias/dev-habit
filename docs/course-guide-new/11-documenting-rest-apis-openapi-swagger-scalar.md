# 11 - Documenting REST APIs: OpenAPI, Swagger, Scalar

## Learning Goals

By the end of this chapter, you should understand:
- How OpenAPI documentation is configured in DevHabit
- How Swagger UI and Scalar are exposed
- How API versions are represented in docs
- How authentication is documented for API consumers

## OpenAPI/Swagger Registration

### Snippet 1: Service Registration

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddSwaggerGen();
builder.Services.ConfigureOptions<ConfigureSwaggerGenOptions>();
builder.Services.ConfigureOptions<ConfigureSwaggerUIOptions>();

builder.Services.ConfigureOptions<ConfigureScalarOptions>();
```

### Snippet 2: Middleware Mapping

Source: `src/DevHabit.Api/Program.cs`

```csharp
app.UseSwagger();
app.UseSwaggerUI();

app.MapScalarApiReference();
```

## Versioned Documentation

### Snippet 3: Swagger Docs per API Version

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

### Snippet 4: Swagger UI Endpoints per Group

Source: `src/DevHabit.Api/Configurations/Swagger/ConfigureSwaggerUIOptions.cs`

```csharp
IEnumerable<string> descriptions = apiVersionDescriptionProvider.ApiVersionDescriptions
    .OrderBy(x => x.ApiVersion)
    .Select(x => x.GroupName);

foreach (string groupName in descriptions)
{
    options.SwaggerEndpoint($"/swagger/{groupName}/swagger.json", groupName);
}
```

## Authentication Documentation in OpenAPI

### Snippet 5: JWT Security Definition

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
        new()
        {
            Reference = new()
            {
                Id = "Bearer",
                Type = ReferenceType.SecurityScheme,
            }
        },
        []
    }
});
```

## Rich Endpoint Documentation Metadata

Controllers include endpoint summary and description attributes used by OpenAPI tools.

### Snippet 6: Endpoint Metadata Example

Source: `src/DevHabit.Api/Controllers/EntriesController.cs`

```csharp
[HttpGet]
[EndpointSummary("Get all entries")]
[EndpointDescription("Retrieves a paginated list of entries with optional filtering by habit, date range, source, archive status, sorting, and field selection.")]
public async Task<IActionResult> GetEntries(...) { ... }
```

## XML Comments Inclusion

### Snippet 7: XML Documentation Integration

Source: `src/DevHabit.Api/Configurations/Swagger/ConfigureSwaggerGenOptions.cs`

```csharp
string xmlFile = $"{Assembly.GetExecutingAssembly().GetName().Name}.xml";
string xmlPath = Path.Combine(AppContext.BaseDirectory, xmlFile);
options.IncludeXmlComments(xmlPath);
```

## Scalar Documentation Configuration

### Snippet 8: Scalar Route and Title

Source: `src/DevHabit.Api/Configurations/Scalar/ConfigureScalarOptions.cs`

```csharp
options.WithOpenApiRoutePattern("/swagger/{documentName}/swagger.json");
options.AddDocuments(descriptions);

options.WithTitle("DevHabit Api - Scalar Docs");
```

## Quick Usage Notes

When API is running:
- Swagger UI: `/swagger`
- Scalar UI: `/scalar`
- OpenAPI JSON by version: `/swagger/{groupName}/swagger.json`

## Simple Analogy

OpenAPI is like a machine-readable user manual:
- Humans read docs in Swagger/Scalar.
- Tools read the same contract to generate clients and validations.

## Common Pitfalls

- Documenting endpoints but forgetting auth requirements.
- Publishing only one versioned spec when API has multiple versions.
- Inconsistent summaries/descriptions across endpoints.

## Practical Exercises

1. Open Swagger and authorize using JWT, then call a protected endpoint.
2. Switch between API versions in docs and compare schemas.
3. Open Scalar and confirm it loads the same version groups from Swagger JSON.

## Next Chapter

Continue with [12 - Course Coverage Gap Matrix and Next Steps](./12-course-coverage-gap-matrix-and-next-steps.md).
