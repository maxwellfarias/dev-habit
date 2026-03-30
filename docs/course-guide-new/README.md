# DevHabit Course Guide v2 (Beginner-First, Chapter-Aligned)

This guide is a practical replacement for watching the full REST API course, using the real `DEV-HABIT` codebase as the teaching material.

Audience:
- Developers with little experience in C# and .NET
- Developers who want gradual explanations, not just API references
- Developers who learn best by reading real code and then practicing

Repository snapshot used for this guide:
- Date: March 29, 2026
- Main API project: `src/DevHabit.Api`
- Tests: `test/DevHabit.UnitTests`, `test/DevHabit.IntegrationTests`, `test/DevHabit.FunctionalTests`

## How To Use This Guide

1. Read chapters in order.
2. Keep the source code open while reading.
3. Run the API locally and execute the `.http` request files.
4. Complete the exercises at the end of each chapter.
5. Use chapter `12` as the final checklist and roadmap.

## Learning Path

1. [00 - Introduction and Learning Strategy](./00-introduction-and-learning-strategy.md)
2. [01 - REST Introduction](./01-rest-introduction.md)
3. [02 - Building REST APIs: CRUD and Persistence](./02-building-rest-apis-crud-and-persistence.md)
4. [03 - Building REST APIs: Querying and Representation](./03-building-rest-apis-querying-and-representation.md)
5. [04 - Validation, Problem Details, and Exception Handling](./04-validation-problem-details-and-exception-handling.md)
6. [05 - HATEOAS, Content Negotiation, Versioning, and Change Management](./05-hateoas-content-negotiation-versioning-change-management.md)
7. [06 - Authentication and Authorization](./06-authentication-and-authorization.md)
8. [07 - Client Integration, OpenAPI, and HTTP Client Generation](./07-client-integration-openapi-and-http-client-generation.md)
9. [08 - Advanced REST API Concerns](./08-advanced-rest-api-concerns.md)
10. [09 - Asynchronous REST APIs and Background Jobs](./09-asynchronous-rest-apis-and-background-jobs.md)
11. [10 - Testing REST APIs and CI/CD](./10-testing-rest-apis-and-ci-cd.md)
12. [11 - Documenting REST APIs: OpenAPI, Swagger, Scalar](./11-documenting-rest-apis-openapi-swagger-scalar.md)
13. [12 - Course Coverage Gap Matrix and Next Steps](./12-course-coverage-gap-matrix-and-next-steps.md)

## What Makes This Guide Different

- Every chapter includes code snippets extracted from this project.
- Every chapter includes beginner-friendly explanation, analogy, pitfalls, and exercises.
- Missing course topics are not ignored: they include a "Gap Note" and implementation blueprint for this codebase.

## Suggested Local Workflow

1. Start infrastructure:

```bash
docker compose up -d
```

2. Run API:

```bash
dotnet run --project src/DevHabit.Api
```

3. Test quickly with request files in `src/DevHabit.Api/Requests`.

## Documentation Quality Checklist (Used While Writing)

- Syllabus coverage: every listed course topic appears at least once.
- Source fidelity: snippets map to existing files.
- Practicality: every chapter has actionable exercises.
- Beginner support: explanations use plain English and concrete analogies.

Proceed to chapter 00.
