# 12 - Asynchronous APIs and Jobs

## Goal

Understand how DevHabit handles long-running work asynchronously using job resources and Quartz background processing.

## Concepts Covered

- Building asynchronous REST APIs
- Background job orchestration with Quartz
- Entry import workflow
- Scheduled automation jobs

## Code Walkthrough

### 1) Asynchronous API pattern: create job + poll status

Source: `src/DevHabit.Api/Controllers/EntryImportsController.cs`

```csharp
[HttpPost]
public async Task<IActionResult> CreateImportJob(CreateEntryImportJobDto createImportJob, ...)
{
    ...
    EntryImportJob importJob = createImportJob.ToEntity(userId, memoryStream.ToArray());
    _dbContext.EntryImportJobs.Add(importJob);
    await _dbContext.SaveChangesAsync(cancellationToken);

    // Schedule processing after job record exists
    IJobDetail jobDetail = JobBuilder.Create<ProcessEntryImportJob>()
        .WithIdentity($"process-entry-import-{importJob.Id}")
        .UsingJobData("importJobId", importJob.Id)
        .Build();

    ITrigger trigger = TriggerBuilder.Create().StartNow().Build();
    await scheduler.ScheduleJob(jobDetail, trigger, cancellationToken);

    return CreatedAtAction(nameof(GetImportJob), new { id = importJob.Id }, importJob.ToDto());
}
```

Key point:

- Client gets a job resource immediately, then checks progress via `GET /api/entries/imports/{id}`.

### 2) Job processor for CSV imports

Source: `src/DevHabit.Api/Jobs/EntryImport/ProcessEntryImportJob.cs`

```csharp
public async Task Execute(IJobExecutionContext context)
{
    string importJobId = context.MergedJobDataMap.GetString("importJobId")!;
    EntryImportJob? importJob = await dbContext.EntryImportJobs.FirstOrDefaultAsync(...);
    ...
    importJob.Status = EntryImportStatus.Processing;
    ...
    List<CsvEntryRecord> records = csv.GetRecords<CsvEntryRecord>().ToList();
    importJob.TotalRecords = records.Count;

    foreach (var record in records)
    {
        // Validate each record and append success/failure counts
        ...
        importJob.ProcessedRecords++;
    }

    importJob.Status = EntryImportStatus.Completed;
    importJob.CompletedAtUtc = DateTime.UtcNow;
}
```

Key point:

- Background job updates progress counters, making long-running work observable through API.

### 3) Scheduler configuration

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddQuartz(configurator =>
{
    configurator.AddJob<GitHubAutomationSchedulerJob>(options => options.WithIdentity("github-automation-scheduler"));

    configurator.AddTrigger(options =>
    {
        options.ForJob("github-automation-scheduler")
            .WithSimpleSchedule(scheduleBuilder =>
            {
                GitHubAutomationOptions settings = builder.Configuration
                    .GetSection(GitHubAutomationOptions.SectionName)
                    .Get<GitHubAutomationOptions>()!;

                scheduleBuilder.WithIntervalInMinutes(settings.ScanIntervalInMinutes).RepeatForever();
            });
    });
});
```

Key point:

- Job frequency is configurable, not hardcoded into business logic.

### 4) Cleanup and automation jobs

Sources:

- `src/DevHabit.Api/Jobs/EntryImport/CleanUpEntryImportJob.cs`
- `src/DevHabit.Api/Jobs/GitHub/GitHubAutomationSchedulerJob.cs`
- `src/DevHabit.Api/Jobs/GitHub/GitHubHabitProcessorJob.cs`

What they do:

- Remove old/stale import jobs.
- Periodically scan automation-enabled habits.
- Fetch GitHub events and create entries automatically.

## Async REST Pattern Used Here

- Client uploads CSV -> receives import job resource (`Created`).
- Server processes in background.
- Client polls import job endpoint for status (`Pending`, `Processing`, `Completed`, `Failed`).

This pattern avoids long request timeouts and keeps API responsive.

## Simple Analogy

It works like a dry-cleaning ticket:

- You drop clothes (request).
- You receive ticket number (job resource id).
- Cleaning happens behind the counter (background processing).
- You check ticket status later (polling endpoint).

## Common Pitfalls

- Running heavy work inside request thread.
- Not persisting job state/progress.
- Missing cleanup strategy for old jobs.
- Assuming one-shot external automation fetch is always enough.

## Quick Exercise

1. Submit `POST /api/entries/imports` with CSV.
2. Poll `GET /api/entries/imports/{id}` until status changes.
3. Verify imported entries through `GET /api/entries`.
4. Read functional test `EntryImportFlowTests` to connect API and async behavior end-to-end.

