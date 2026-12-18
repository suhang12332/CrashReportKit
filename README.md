# CrashReportKit

A Swift Package for collecting Minecraft game crash diagnostics into a single zip archive and exporting them from the macOS save panel. This package is used by [Swift Craft Launcher](https://github.com/suhang12332/Swift-Craft-Launcher).

## Features

- Packages the game process stdout/stderr log, `crash-reports/`, `logs/latest.log`, and `logs/crash_assistant/` into one zip archive
- Captures the game process stdout/stderr directly to `logs/launcher/process.log` without a pipe
- Records the raw launch command at the top of the process log
- Asynchronous export with a structured `CrashReportOutcome`
- System save panel with default `crash-report-<game directory name>.zip` filename and Finder reveal
- Only existing sources are included; missing logs or directories are skipped

## Entry Points

- `CrashReportSavePanel`: presents the save panel, exports the archive, and reveals it in Finder
- `CrashReportExporter`: asynchronous export API and default process log path
- `CrashReportCollector`: collects available crash sources and builds the zip archive
- `ProcessLogRecorder`: captures a `Process` stdout/stderr into the process log
- `CrashReportRequest`, `CrashReportOutcome`: export input and result models
