//
//  CrashReportCollector.swift
//  CrashReportKit
//
//  © 2025 Swift Craft Launcher Team. All rights reserved.
//

import Foundation
import ZIPFoundation

/// Collects game crash diagnostics into a single zip archive.
///
/// The archive contains:
/// - `process/process.log` — combined stdout/stderr of the game process, if provided
/// - `crash-reports/...` — every regular file under `<gameDirectory>/crash-reports`
/// - `logs/latest.log` — the game's latest log
/// - `logs/crash_assistant/...` — every regular file under `<gameDirectory>/logs/crash_assistant`
public struct CrashReportCollector: Sendable {
    private enum Layout {
        static let processLog = "process/process.log"
        static let crashReportsDirectory = "crash-reports"
        static let latestLog = "logs/latest.log"
        static let crashAssistantDirectory = "logs/crash_assistant"
    }

    public init() { }

    /// Collects all available crash sources and writes them to `request.outputURL`.
    public func collect(_ request: CrashReportRequest) throws -> URL {
        let fileManager = FileManager.default
        let gameDirectory = request.gameDirectory.standardizedFileURL
        var plannedFiles: [(source: URL, archivePath: String)] = []

        if let processLogURL = request.processLogURL,
           let file = regularFileInfo(at: processLogURL) {
            plannedFiles.append((file, Layout.processLog))
        }

        let crashReportsDirectory = gameDirectory
            .appendingPathComponent(Layout.crashReportsDirectory, isDirectory: true)
        for file in regularFilesRecursively(
            in: crashReportsDirectory,
            archiveRoot: Layout.crashReportsDirectory,
        ) {
            plannedFiles.append((file.url, file.archivePath))
        }

        let latestLogURL = gameDirectory.appendingPathComponent(Layout.latestLog)
        if let file = regularFileInfo(at: latestLogURL) {
            plannedFiles.append((file, Layout.latestLog))
        }

        let crashAssistantDirectory = gameDirectory
            .appendingPathComponent(Layout.crashAssistantDirectory, isDirectory: true)
        for file in regularFilesRecursively(
            in: crashAssistantDirectory,
            archiveRoot: Layout.crashAssistantDirectory,
        ) {
            plannedFiles.append((file.url, file.archivePath))
        }

        let outputURL = request.outputURL
        try fileManager.createDirectory(
            at: outputURL.deletingLastPathComponent(),
            withIntermediateDirectories: true,
        )
        if fileManager.fileExists(atPath: outputURL.path) {
            try fileManager.removeItem(at: outputURL)
        }

        let archive = try Archive(url: outputURL, accessMode: .create)
        for file in plannedFiles {
            try archive.addEntry(
                with: file.archivePath,
                fileURL: file.source,
                compressionMethod: .deflate,
            )
        }
        return outputURL
    }

    // MARK: - File discovery

    private struct RecursiveFileInfo {
        let url: URL
        let archivePath: String
    }

    private static let resourceKeys: Set<URLResourceKey> = [
        .isRegularFileKey,
    ]

    private func regularFileInfo(at url: URL) -> URL? {
        let standardized = url.standardizedFileURL
        guard let values = try? standardized.resourceValues(forKeys: Self.resourceKeys),
              values.isRegularFile == true else {
            return nil
        }
        return standardized
    }

    private func regularFilesRecursively(
        in directory: URL,
        archiveRoot: String,
    ) -> [RecursiveFileInfo] {
        let standardizedDirectory = directory.standardizedFileURL
        guard let enumerator = FileManager.default.enumerator(
            at: standardizedDirectory,
            includingPropertiesForKeys: Array(Self.resourceKeys),
            options: [.skipsHiddenFiles, .skipsPackageDescendants],
        ) else {
            return []
        }

        let directoryPrefix = standardizedDirectory.path + "/"
        var results: [RecursiveFileInfo] = []

        while let url = enumerator.nextObject() as? URL {
            guard let values = try? url.resourceValues(forKeys: Self.resourceKeys),
                  values.isRegularFile == true else {
                continue
            }
            let path = url.standardizedFileURL.path
            let relativePath = String(path.dropFirst(directoryPrefix.count))
            results.append(
                RecursiveFileInfo(
                    url: url.standardizedFileURL,
                    archivePath: "\(archiveRoot)/\(relativePath)",
                ),
            )
        }

        return results.sorted { $0.archivePath < $1.archivePath }
    }
}
