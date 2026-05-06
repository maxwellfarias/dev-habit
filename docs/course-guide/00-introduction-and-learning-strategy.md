# 00 - Introduction and Learning Strategy

## Goal

Learn how to study the `DevHabit` repository like a complete course, even if you do not watch the original video lessons.

By the end of this module, you should know:

- what this written guide replaces
- where to start in the codebase
- how to practice while reading
- which files matter most for a beginner

## Course Topics Covered

- Agenda, instructor, and course structure replacement
- How to use this written course
- Recommended study order
- How to read the codebase
- How to use `.http` files, tests, and setup instructions while learning

## What This Module Replaces

In the original course, the introduction explains the agenda, the structure of the lessons, and how to study effectively.

This written guide replaces that experience with something more practical:

- the repository becomes your classroom
- the source code becomes your main teaching material
- the request files and tests become your exercises

Think of this module as your learning map before the real technical chapters begin.

## Who This Guide Is For

This guide was written for you if one or more of these are true:

- you know basic programming, but C# and .NET still feel new
- you understand the idea of HTTP requests and responses, but REST still feels abstract
- you want to learn by reading real code instead of only reading framework documentation
- you prefer a slower, clearer explanation than a fast video lesson

You do **not** need to be an advanced ASP.NET Core developer before starting.

## Where To Look In The Repository First

If you are new to the project, do not try to read every file from top to bottom. That usually creates confusion.

Start with these areas:

| Path | Why it matters |
|---|---|
| `README.md` | Explains what the project does and how to run it |
| `src/DevHabit.Api/Program.cs` | Shows the application pipeline from startup to endpoint mapping |
| `src/DevHabit.Api/DependencyInjection.cs` | Shows which services and framework features are enabled |
| `src/DevHabit.Api/Controllers` | Shows the public HTTP surface of the API |
| `src/DevHabit.Api/Dtos` | Shows the request and response contracts |
| `src/DevHabit.Api/Requests` | Gives ready-to-run HTTP examples |
| `test/DevHabit.FunctionalTests` | Shows complete end-to-end usage flows |
| `.github/workflows/pipeline.yml` | Shows how the project is validated automatically |

If you only remember one idea from this section, remember this:

> Start from the outside of the system and move inward.

In practice, that means:

1. `README.md`
2. `Program.cs`
3. controllers
4. DTOs
5. services and database code
6. tests

## Step 1: Start With The Root README

The root `README.md` gives you the fastest high-level overview of the project.

It tells you:

- what the API is for
- which technologies are used
- how to run the project
- where the learning documentation lives

Example commands from `README.md`:

```bash
docker compose up -d
dotnet run --project src/DevHabit.Api
```

What this does:

- `docker compose up -d` starts the support services, such as PostgreSQL
- `dotnet run --project src/DevHabit.Api` starts the ASP.NET Core API project

Why it matters:

- Beginners often try to understand code before they can run the project
- Running the API early makes the code much easier to understand

Course concept this teaches:

- A real API project is not just source code
- It also includes infrastructure, configuration, documentation, and a practical workflow

## Step 2: Treat `Program.cs` As The Front Door

If the repository were a building, `Program.cs` would be the front door and traffic coordinator.

Source: `src/DevHabit.Api/Program.cs`

```csharp
var builder = WebApplication.CreateBuilder(args);

builder.AddApiServices();
builder.AddErrorHandling();
builder.AddDatabase();
builder.AddObservability();
builder.AddApplicationServices();
builder.AddAuthenticationServices();
builder.AddBackgroundJobs();
builder.AddCorsPolicy();
builder.AddRateLimiting();

var app = builder.Build();

app.UseSwagger();
app.UseSwaggerUI();
app.MapScalarApiReference();

app.UseAuthentication();
app.UseAuthorization();
app.UseRateLimiter();
app.UseEtagCaching();

app.MapControllers();
```

What this code does:

- creates the web application
- registers features such as database access, authentication, and rate limiting
- builds the middleware pipeline
- maps controller endpoints

Why it matters:

- This file shows the main capabilities of the API before you study any individual controller
- It helps you answer an important beginner question: "What kind of application is this?"

Course concept this teaches:

- ASP.NET Core applications are built from configured services plus an HTTP request pipeline

## Step 3: Use `DependencyInjection.cs` As Your Architecture Map

`Program.cs` tells you **that** services exist.  
`DependencyInjection.cs` tells you **which** services exist and how they are configured.

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddControllers(options =>
{
    options.ReturnHttpNotAcceptable = true;
})
.AddNewtonsoftJson(options =>
{
    options.SerializerSettings.ContractResolver = new CamelCasePropertyNamesContractResolver();
});

builder.Services.AddApiVersioning(options =>
{
    options.DefaultApiVersion = new ApiVersion(1.0);
    options.AssumeDefaultVersionWhenUnspecified = true;
    options.ReportApiVersions = true;
});

builder.Services.AddProblemDetails(...);
builder.Services.AddSwaggerGen();
builder.Services.AddAuthentication(...).AddJwtBearer(...);
builder.Services.AddQuartz(...);
builder.Services.AddRateLimiter(...);
```

What this code does:

- enables controllers and JSON formatting
- enables API versioning
- enables Problem Details for errors
- enables Swagger/OpenAPI
- enables JWT authentication
- enables background jobs and rate limiting

Why it matters:

- This is one of the best files for understanding the project's architecture quickly
- It also shows which course topics are really implemented in the repository

Course concept this teaches:

- Dependency injection is a central pattern in ASP.NET Core
- Most cross-cutting behavior is registered once and then used across the whole app

## Step 4: Use The Request Files As Your Lab

The `.http` files inside `src/DevHabit.Api/Requests` are one of the most beginner-friendly parts of the repository.

They show real requests you can send without writing a custom client application.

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

Source: `src/DevHabit.Api/Requests/habits.http`

```http
### Get Habits
GET {{devHabitApiHostAddress}}/api/habits
Authorization: Bearer {{token}}
Accept: application/vnd.dev-habit.hateoas+json
```

What these files do:

- show real endpoints
- show required headers
- show request bodies
- show the order in which common actions happen

Why they matter:

- They remove guesswork
- They help you move from "I understand the code" to "I can actually call the API"

Course concept this teaches:

- API learning should be interactive
- Reading and sending requests together is much more effective than reading alone

## Step 5: Use Functional Tests To Learn Full User Flows

Many beginners avoid tests because they look advanced.  
In this project, functional tests are one of the best learning tools.

Source: `test/DevHabit.FunctionalTests/Tests/HabitEntryFlowTests.cs`

```csharp
// Step 1: Register a new user
HttpResponseMessage registerResponse = await client.PostAsJsonAsync(Routes.AuthRoutes.Register, registerUserDto);

// Step 2: Login to get the token
HttpResponseMessage loginResponse = await client.PostAsJsonAsync(Routes.AuthRoutes.Login, loginUserDto);

// Step 3: Create a habit
HttpResponseMessage createHabitResponse = await client.PostAsJsonAsync(Routes.HabitRoutes.Create, createHabitDto);

// Step 4: Create first entry
client.DefaultRequestHeaders.Add(IdempotencyKeyHeader, Guid.NewGuid().ToString());
HttpResponseMessage createFirstEntryResponse = await client.PostAsJsonAsync(Routes.EntryRoutes.Create, createFirstEntryDto);

// Step 6: Get all entries and verify
HttpResponseMessage getEntriesResponse = await client.GetAsync(
    new Uri($"{Routes.EntryRoutes.GetAll}?habit_id={createdHabit.Id}", UriKind.Relative));
```

What this code does:

- acts like a real client
- registers a user
- logs in
- uses the JWT token
- creates resources
- reads them back and verifies results

Why it matters:

- It shows the API from a user's point of view
- It connects isolated endpoints into one realistic story

Course concept this teaches:

- Good API design is easier to understand when you see complete workflows, not just isolated methods

## Step 6: Read The CI Pipeline As A Quality Checklist

A beginner-friendly way to understand project expectations is to inspect the automated pipeline.

Source: `.github/workflows/pipeline.yml`

```yaml
- name: Restore
  run: dotnet restore DevHabit.slnx

- name: Build
  run: dotnet build DevHabit.slnx -c Release --no-restore --nologo

- name: Test
  run: dotnet test DevHabit.slnx -c Release --no-restore --no-build --nologo --verbosity quiet

- name: Publish
  run: dotnet publish src/DevHabit.Api -c Release --no-restore --no-build --nologo
```

What this pipeline does:

- restores dependencies
- builds the solution
- runs tests
- publishes the API

Why it matters:

- It shows what "finished work" means in this repository
- It reminds you that professional projects are validated by automation, not only by manual testing

Course concept this teaches:

- Real API development includes build quality, test quality, and deployment readiness

## Recommended Reading Order

Use this order if you want the smoothest learning path:

1. Read this module.
2. Read [01 - REST Introduction](./01-rest-introduction.md).
3. Open `src/DevHabit.Api/Program.cs`.
4. Open one controller, preferably `HabitsController`.
5. Open the matching DTOs in `src/DevHabit.Api/Dtos`.
6. Run the matching `.http` request file.
7. Read one functional test that uses the same feature.

This order works well because it moves from:

- broad overview
- to real HTTP surface
- to request and response contracts
- to implementation details
- to automated verification

## Suggested Hands-On Workflow

Use this small routine while reading each module:

1. Read the explanation in the guide.
2. Open the referenced source file.
3. Run or inspect the related `.http` request.
4. Predict what the API should return.
5. Compare your expectation with the controller and DTO code.
6. Check the tests to confirm your understanding.

If you do this consistently, you will learn much faster than by passively reading.

## Beginner Pitfalls

- Reading every folder at once instead of starting with the API surface
- Confusing entities with DTOs
- Ignoring headers such as `Authorization` and `Accept`
- Skipping the request files and only reading controller code
- Treating tests as "extra" material instead of learning material
- Trying to memorize framework syntax before understanding the request flow

## Practice Checklist

Before moving to the next module, make sure you can answer these questions:

- [ ] What is the purpose of `Program.cs`?
- [ ] Why is `DependencyInjection.cs` useful when learning the architecture?
- [ ] Where do you look for real example requests?
- [ ] Which test file shows a complete register -> login -> create -> read flow?
- [ ] What is the difference between a controller, a DTO, and a service in this project?

## Summary

You do not need the course videos to start learning from this repository effectively.

The most productive approach is:

- begin with the root README
- treat `Program.cs` as the application entry map
- use `DependencyInjection.cs` to understand system capabilities
- use `.http` files as a practice lab
- use functional tests to understand complete user journeys

Now that you know **how** to study the project, the next module explains **what kind of API** this project is trying to build: a REST API.
