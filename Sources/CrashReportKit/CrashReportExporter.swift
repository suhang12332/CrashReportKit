//
//  CrashReportExporter.swift
//  CrashReportKit
//
//  © 2025 Swift Craft Launcher Team. All rights reserved.
//

import Foundation

/// Result of exporting a crash report archive.
public struct CrashReportOutcome: Sendable, Equatable {
    public let archiveURL: URL?
    public let errorDescription: String?

    public init(archiveURL: URL?, errorDescription: String?) {
        self.archiveURL = archiveURL
        self.errorDescription = errorDescription
    }
}

/// Exports a game's available crash diagnostics into a single zip archive.
public struct CrashReportExporter: Sendable {
    public init() { }

    public func export(
        gameDirectory: URL,
        outputURL: URL,
        processLogURL: URL? = nil,
    ) async -> CrashReportOutcome {
        let request = CrashReportRequest(
            gameDirectory: gameDirectory,
            processLogURL: processLogURL,
            outputURL: outputURL,
        )

        return await Task.detached(priority: .utility) {
            do {
                let archiveURL = try CrashReportCollector().collect(request)
                return CrashReportOutcome(archiveURL: archiveURL, errorDescription: nil)
            } catch {
                return CrashReportOutcome(archiveURL: nil, errorDescription: error.localizedDescription)
            }
        }.value
    }

    /// The path where the launcher captures a game process's combined stdout/stderr.
    public static func defaultProcessLogURL(for gameDirectory: URL) -> URL {
        gameDirectory
            .standardizedFileURL
            .appendingPathComponent("logs", isDirectory: true)
            .appendingPathComponent("launcher", isDirectory: true)
            .appendingPathComponent("process.log")
    }
}
