# DevHabit .NET Learning Path (Beginner-First)

This documentation turns the `DevHabit` repository into a structured learning path for developers with little C# and .NET experience.

You will learn the course concepts in a gradual order, using real code from this project.

Repository snapshot for this guide: **March 29, 2026**.

## Who This Is For

- Developers new to C# and ASP.NET Core.
- Developers who prefer learning by reading real project code.
- Developers who want REST API fundamentals plus advanced API topics.

## How To Use This Guide

1. Read modules in order.
2. Run the API locally while reading (`dotnet run --project src/DevHabit.Api`).
3. Try each "Quick Exercise" before moving to the next module.
4. Use the "Common Pitfalls" section to avoid beginner mistakes.
5. If a topic is not implemented in this repository, follow the "Gap Note" and "Next Step" guidance.

## Prerequisites

- Basic programming knowledge (variables, functions, classes).
- .NET SDK 9 installed.
- Docker (for PostgreSQL and support services).
- Basic HTTP knowledge (request/response idea).

## Learning Path

1. [01 - REST Foundations](./01-rest-foundations.md)
2. [02 - Project Setup and Architecture](./02-project-setup-and-architecture.md)
3. [03 - HTTP Methods, Status Codes, and CRUD](./03-http-methods-status-and-crud.md)
4. [04 - EF Core and Persistence](./04-ef-core-and-persistence.md)
5. [05 - Query Capabilities](./05-query-capabilities.md)
6. [06 - Resources, Child Resources, and Batch](./06-resources-child-resources-and-batch.md)
7. [07 - Validation, Problem Details, and Exceptions](./07-validation-problem-details-and-exceptions.md)
8. [08 - HATEOAS, Content Negotiation, and Versioning](./08-hateoas-content-negotiation-and-versioning.md)
9. [09 - Authentication and Authorization](./09-authentication-and-authorization.md)
10. [10 - External Integrations and Encryption](./10-external-integrations-and-encryption.md)
11. [11 - Advanced REST Concerns](./11-advanced-rest-concerns.md)
12. [12 - Asynchronous APIs and Jobs](./12-asynchronous-apis-and-jobs.md)
13. [13 - Testing Strategy and CI/CD](./13-testing-strategy-and-cicd.md)
14. [14 - OpenAPI, Swagger, and Scalar](./14-openapi-swagger-and-scalar.md)
15. [15 - Course Gap Matrix and Next Steps](./15-course-gap-matrix-and-next-steps.md)

## Module Template

Each module follows the same structure:

- Goal
- Concepts Covered
- Code Walkthrough (real snippets from this repository)
- Simple Analogy
- Common Pitfalls
- Quick Exercise

## Important Note About Full Syllabus Coverage

This guide covers the **full course syllabus**.  
When a topic does not exist in the current repository (for example, React client UI or webhook endpoint implementation), the module clearly marks it as:

- `Not implemented in this repository`

And includes:

- Why it matters
- How it would be added
- A practical next implementation step

