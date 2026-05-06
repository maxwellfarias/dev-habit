# DevHabit Course Guide

This guide is a written replacement for the video course that inspired this project.  
It teaches REST API design and implementation by walking through the real `DevHabit` codebase, step by step, in beginner-friendly English.

Repository snapshot used for this guide:

- Date: April 2, 2026
- Main API project: `src/DevHabit.Api`
- Test projects: `test/DevHabit.UnitTests`, `test/DevHabit.IntegrationTests`, `test/DevHabit.FunctionalTests`

## Who This Guide Is For

- Developers with little experience in C# and .NET
- Developers who prefer learning from code and documentation instead of videos
- Developers who want to understand how a production-style REST API is organized in ASP.NET Core

## How To Use This Guide

1. Read the modules in order.
2. Keep the codebase open while reading.
3. Run the API and the `.http` request files as you study.
4. Compare documentation examples with the real controller, DTO, and service code.
5. Use the exercises at the end of each module to confirm understanding.

## Available Modules

1. [00 - Introduction and Learning Strategy](./00-introduction-and-learning-strategy.md)
2. [01 - REST Introduction](./01-rest-introduction.md)
3. [02 - HTTP Methods, Status Codes, REST Design, and EF Core](./02-http-methods-status-codes-rest-design-and-ef-core.md)
4. [03 - CRUD Operations With Real Resources](./03-crud-operations-with-real-resources.md)
5. [04 - Validation, Problem Details, and Exception Handling](./04-validation-problem-details-and-exception-handling.md)
6. [05 - Searching, Filtering, Sorting, Pagination, and Data Shaping](./05-searching-filtering-sorting-pagination-and-data-shaping.md)
7. [06 - HATEOAS, Content Negotiation, Versioning, and Change Management](./06-hateoas-content-negotiation-versioning-and-change-management.md)
8. [07 - Authentication, Identity, JWT, and Refresh Tokens](./07-authentication-identity-jwt-and-refresh-tokens.md)

## Planned Next Modules

The next batches will expand this guide with:

- Advanced REST API concerns, testing, and documentation

## Suggested Local Workflow

```bash
docker compose up -d
dotnet run --project src/DevHabit.Api
```

Then use the request files in `src/DevHabit.Api/Requests` or the generated API UIs:

- Swagger UI
- Scalar API Reference

## Guide Principles

- Every module should use real examples from this repository.
- Explanations should stay simple without becoming shallow.
- Missing course topics will be clearly marked when the repository does not implement them.
- Exercises should be practical and tied to the project, not generic theory.
