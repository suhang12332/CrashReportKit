//
//  ProcessLogRecorder.swift
//  CrashReportKit
//
//  © 2025 Swift Craft Launcher Team. All rights reserved.
//

import Foundation

/// Captures the complete stdout/stderr of a `Process` into a log file.
///
/// The process writes directly to a file descriptor, so the capture starts
/// before `run()` and ends when the process terminates. Because no pipe is
/// involved, the child can never block on a full pipe buffer.
public final class ProcessLogRecorder {
    /// The file containing the combined stdout/stderr output.
    public let fileURL: URL

    private var fileHandle: FileHandle?

    /// Creates a recorder that writes to the launcher's process log for a game directory.
    public init(gameDirectory: URL) throws {
        let logURL = CrashReportExporter.defaultProcessLogURL(for: gameDirectory)
        try FileManager.default.createDirectory(
            at: logURL.deletingLastPathComponent(),
            withIntermediateDirectories: true,
        )
        try Data().write(to: logURL)
        fileURL = logURL
        fileHandle = try FileHandle(forWritingTo: logURL)
        fileHandle?.seekToEndOfFile()
    }

    deinit {
        closeHandle()
    }

    /// Routes the process stdout and stderr into the recorder's log file.
    ///
    /// The raw launch command (executable followed by its arguments, unmodified)
    /// is written first so the log records exactly how the process was started.
    public func attach(to process: Process) {
        guard let fileHandle else { return }
        let executable = process.executableURL.map { [$0.path] } ?? []
        let command = (executable + (process.arguments ?? [])).joined(separator: " ")
        try? fileHandle.write(contentsOf: Data((command + "\n").utf8))
        process.standardOutput = fileHandle
        process.standardError = fileHandle
    }

    /// Closes the underlying file handle after the process has terminated.
    public func finish() {
        closeHandle()
    }

    /// Removes the captured process log.
    public func remove() {
        closeHandle()
        try? FileManager.default.removeItem(at: fileURL)
    }

    private func closeHandle() {
        guard let fileHandle else { return }
        self.fileHandle = nil
        try? fileHandle.synchronize()
        try? fileHandle.close()
    }
}
