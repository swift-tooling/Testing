# Testing

`Testing` is the test engine: definitions, the runner, results, plain text reporting and a basic command line. `TestFlows` builds on it.

## Boundary

One external dependency, Atomos (the monotonic clock). Everything in TestFlows' dependency graph tests itself with `Testing` alone, so nothing from that graph can be added here. That includes Position, IO, Readers and Writers: `TestSourceLocation` is its own type for this reason.

`Testing` has no colour, diffs, JSON, files or snapshots. Those are TestFlows'. A reporter takes them in through `TestReportTheme`.

## What it owns

- `Test`, `TestSuite`: definitions, inherited tags, skips, expected failures.
- `Expect`: assertions. Each takes an optional label and records where it was written.
- `TestRunner`: selection and execution, sending `TestExecutionEvent`s to a `TestEventSink`.
- `PlainTextTestProjector`: the one report layout, projected per event, so a report is written while the run goes on.
- `TestCLI`, `TestArguments`, `TestOption`: the entry point and command line of a test executable.
- Fixtures, `TestCases`, `TestProperty`.

## Rules the runner keeps

- A run that tested nothing has failed. So has a run asked for a name that doesn't exist.
- Steps written in a plain test body never run; the runner fails such a test.
- Tests that share a name all run.

`Test`'s forms are ranked for overload resolution: TestFlows' list of steps, then a plain body, then a body returning diagnostics. Changing an attribute there can make steps silently disappear, which is what the second rule catches.

## Tests

`sbm test` runs `Tests/`, product `t_testing`.
