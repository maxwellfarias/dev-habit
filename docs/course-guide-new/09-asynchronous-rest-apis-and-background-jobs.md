# 09 - Asynchronous REST APIs and Background Jobs

## Learning Goals

By the end of this chapter, you should understand:
- How to model long-running processes as REST resources
- How DevHabit uses Quartz for background processing
- How entry import jobs move through lifecycle states
- How GitHub automation jobs are scheduled and executed

## Asynchronous REST Pattern in DevHabit

Pattern used:
1. Client submits work request (`POST /api/entries/imports`)
2. API returns job resource (`201 Created`)
3. Background worker processes job
4. Client polls job status (`GET /api/entries/imports/{id}`)

## Import Job Creation Endpoint

### Snippet 1: Create Job and Schedule Background Processing

Source: `src/DevHabit.Api/Controllers/EntryImportsController.cs`

```csharp
[HttpPost]
public async Task<IActionResult> CreateImportJob(CreateEntryImportJobDto createImportJob, ...)
{
    using MemoryStream memoryStream = new();
    await createImportJob.File.CopyToAsync(memoryStream, cancellationToken);

    EntryImportJob importJob = createImportJob.ToEntity(userId, memoryStream.ToArray());

    _dbContext.EntryImportJobs.Add(importJob);
    await _dbContext.SaveChangesAsync(cancellationToken);

    IScheduler scheduler = await _schedulerFactory.GetScheduler(cancellationToken);

    IJobDetail jobDetail = JobBuilder.Create<ProcessEntryImportJob>()
        .WithIdentity($"process-entry-import-{importJob.Id}")
        .UsingJobData("importJobId", importJob.Id)
        .Build();

    ITrigger trigger = TriggerBuilder.Create()
        .WithIdentity($"process-entry-import-trigger-{importJob.Id}")
        .StartNow()
        .Build();

    await scheduler.ScheduleJob(jobDetail, trigger, cancellationToken);

    return CreatedAtAction(nameof(GetImportJob), new { id = importJob.Id }, importJob.ToDto());
}
```

## Import Processing Job

### Snippet 2: CSV Processing and Progress Tracking

Source: `src/DevHabit.Api/Jobs/EntryImport/ProcessEntryImportJob.cs`

```csharp
importJob.Status = EntryImportStatus.Processing;
await dbContext.SaveChangesAsync(context.CancellationToken);

List<CsvEntryRecord> records = csv.GetRecords<CsvEntryRecord>().ToList();
importJob.TotalRecords = records.Count;

foreach (var record in records)
{
    try
    {
        Habit? habit = await dbContext.Habits
            .FirstOrDefaultAsync(x => x.Id == record.HabitId && x.UserId == importJob.UserId, context.CancellationToken);

        if (habit is null)
        {
            throw new InvalidOperationException(...);
        }

        dbContext.Entries.Add(new Entry { ... Source = EntrySource.FileImport, ... });
        importJob.SuccessfulRecords++;
    }
    catch
    {
        importJob.FailedRecords++;
        importJob.Errors.Add("Error processing record");
    }
    finally
    {
        importJob.ProcessedRecords++;
    }
}

importJob.Status = EntryImportStatus.Completed;
importJob.CompletedAtUtc = DateTime.UtcNow;
```

## Scheduled Cleanup Job

### Snippet 3: Lifecycle Maintenance

Source: `src/DevHabit.Api/Jobs/EntryImport/CleanUpEntryImportJob.cs`

```csharp
// Delete completed jobs older than 7 days
int deletedCount = await dbContext.EntryImportJobs
    .Where(x => x.Status == Entities.EntryImportStatus.Completed)
    .Where(x => x.CompletedAtUtc < completedJobsCutoffDate)
    .ExecuteDeleteAsync(context.CancellationToken);
```

Why this matters:
- Asynchronous systems need housekeeping to avoid unbounded data growth.

## GitHub Automation Scheduling

### Snippet 4: Scheduler Job Creates Processor Jobs

Source: `src/DevHabit.Api/Jobs/GitHub/GitHubAutomationSchedulerJob.cs`

```csharp
List<Habit> habitsToProcess = await dbContext.Habits
    .Where(x => x.AutomationSource == AutomationSource.GitHub && !x.IsArchived)
    .ToListAsync(context.CancellationToken);

foreach (var habit in habitsToProcess)
{
    IJobDetail jobDetail = JobBuilder.Create<GitHubHabitProcessorJob>()
        .WithIdentity($"github-habit-{habit.Id}", "github-habits")
        .UsingJobData("habitId", habit.Id)
        .Build();

    ITrigger trigger = TriggerBuilder.Create()
        .WithIdentity($"github-habit-{habit.Id}", "github-habits")
        .StartNow()
        .Build();

    await context.Scheduler.ScheduleJob(jobDetail, trigger);
}
```

## GitHub Processor Job

### Snippet 5: External Data -> Internal Entries

Source: `src/DevHabit.Api/Jobs/GitHub/GitHubHabitProcessorJob.cs`

```csharp
IReadOnlyList<GitHubEventDto> pageEvents = await gitHubService
    .GetUserEventsAsync(profile.Login, accessToken, page, perPage, context.CancellationToken);

List<GitHubEventDto> pushEvents = gitHubEvents.Where(x => x.Type == PushEventType).ToList();

foreach (var pushEvent in pushEvents)
{
    bool exists = await dbContext.Entries.AnyAsync(
        x => x.HabitId == habitId && x.ExternalId == pushEvent.Id,
        context.CancellationToken);

    if (exists)
    {
        continue; // Prevent duplicates
    }

    dbContext.Entries.Add(new Entry
    {
        Id = Entry.CreateNewId(),
        HabitId = habitId,
        Source = EntrySource.Automation,
        ExternalId = pushEvent.Id,
        ...
    });
}
```

## Quartz Registration

### Snippet 6: Background Jobs in Dependency Injection

Source: `src/DevHabit.Api/DependencyInjection.cs`

```csharp
builder.Services.AddQuartz(configurator =>
{
    configurator.AddJob<GitHubAutomationSchedulerJob>(options => options.WithIdentity("github-automation-scheduler"));
    ...

    configurator.AddJob<CleanUpEntryImportJob>(options => options.WithIdentity("cleanup-entry-imports"));
    ...
});

builder.Services.AddQuartzHostedService(options => options.WaitForJobsToComplete = true);
```

## Simple Analogy

Asynchronous API design is like leaving clothes at a laundry shop:
- You submit the bag (create job).
- You get a ticket (job ID).
- Work happens in the background.
- You check status until pickup is ready.

## Common Pitfalls

- Running heavy import processing directly in request thread.
- Not storing progress counters for long-running jobs.
- Missing duplicate-protection when importing from external event streams.
- Forgetting cleanup policies for completed/failed jobs.

## Practical Exercises

1. Use `entry-import.http` to create an import job, then poll status endpoint.
2. Insert invalid CSV rows and observe `FailedRecords` and `Errors` behavior.
3. Trace job scheduling flow from controller creation to Quartz execution.

## Next Chapter

Continue with [10 - Testing REST APIs and CI/CD](./10-testing-rest-apis-and-ci-cd.md).
