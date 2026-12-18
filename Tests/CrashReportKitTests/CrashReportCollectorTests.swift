//
//  CrashReportCollectorTests.swift
//  CrashReportKitTests
//
//  © 2025 Swift Craft Launcher Team. All rights reserved.
//

import CrashReportKit
import Foundation
import XCTest
import ZIPFoundation

final class CrashReportCollectorTests: XCTestCase {
    private var rootDirectory: URL!
    private var gameDirectory: URL!
    private var outputDirectory: URL!

    override func setUpWithError() throws {
        rootDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("CrashReportCollectorTests-\(UUID().uuidString)", isDirectory: true)
        gameDirectory = rootDirectory.appendingPathComponent("My Game", isDirectory: true)
        outputDirectory = rootDirectory.appendingPathComponent("reports", isDirectory: true)
        try FileManager.default.createDirectory(at: gameDirectory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: rootDirectory)
    }

    private func write(_ content: String, to url: URL) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true,
        )
        try content.write(to: url, atomically: true, encoding: .utf8)
    }

    private func entries(in archiveURL: URL) throws -> [String: Data] {
        let archive = try Archive(url: archiveURL, accessMode: .read)
        var result: [String: Data] = [:]
        for entry in archive {
            var data = Data()
            _ = try archive.extract(entry) { chunk in
                data.append(chunk)
            }
            result[entry.path] = data
        }
        return result
    }

    func testCollectsAllSources() throws {
        let processLog = rootDirectory.appendingPathComponent("process.log")
        try write("stdout line\nstderr line\n", to: processLog)
        try write("crash report one", to: gameDirectory.appendingPathComponent("crash-reports/crash-2024-01-01_00.00.00-client.txt"))
        try write("nested crash report", to: gameDirectory.appendingPathComponent("crash-reports/nested/extra.txt"))
        try write("latest game log", to: gameDirectory.appendingPathComponent("logs/latest.log"))
        try write(
            "crash assistant log",
            to: gameDirectory.appendingPathComponent("logs/crash_assistant/crash_assistant_app.log"),
        )
        try write(
            "nested crash assistant log",
            to: gameDirectory.appendingPathComponent("logs/crash_assistant/nested/extra.log"),
        )

        let outputURL = outputDirectory.appendingPathComponent("report.zip")
        let request = CrashReportRequest(
            gameDirectory: gameDirectory,
            processLogURL: processLog,
            outputURL: outputURL,
        )

        let archiveURL = try CrashReportCollector().collect(request)

        XCTAssertEqual(archiveURL, outputURL)
        XCTAssertTrue(FileManager.default.fileExists(atPath: outputURL.path))

        let archived = try entries(in: outputURL)
        XCTAssertEqual(archived.count, 6)
        XCTAssertNil(archived["manifest.json"])
        XCTAssertEqual(archived["process/process.log"], Data("stdout line\nstderr line\n".utf8))
        XCTAssertEqual(
            archived["crash-reports/crash-2024-01-01_00.00.00-client.txt"],
            Data("crash report one".utf8),
        )
        XCTAssertEqual(archived["crash-reports/nested/extra.txt"], Data("nested crash report".utf8))
        XCTAssertEqual(archived["logs/latest.log"], Data("latest game log".utf8))
        XCTAssertEqual(
            archived["logs/crash_assistant/crash_assistant_app.log"],
            Data("crash assistant log".utf8),
        )
        XCTAssertEqual(
            archived["logs/crash_assistant/nested/extra.log"],
            Data("nested crash assistant log".utf8),
        )
    }

    func testMissingSourcesProduceEmptyArchive() throws {
        let outputURL = outputDirectory.appendingPathComponent("report.zip")
        let request = CrashReportRequest(
            gameDirectory: gameDirectory,
            processLogURL: rootDirectory.appendingPathComponent("missing-process.log"),
            outputURL: outputURL,
        )

        let archiveURL = try CrashReportCollector().collect(request)

        XCTAssertEqual(archiveURL, outputURL)
        let archived = try entries(in: outputURL)
        XCTAssertTrue(archived.isEmpty)
    }

    func testSkipsSymlinksInCrashReports() throws {
        let reportsDirectory = gameDirectory.appendingPathComponent("crash-reports", isDirectory: true)
        try FileManager.default.createDirectory(at: reportsDirectory, withIntermediateDirectories: true)
        try write("real report", to: reportsDirectory.appendingPathComponent("real.txt"))
        try write("outside", to: rootDirectory.appendingPathComponent("outside.txt"))
        try FileManager.default.createSymbolicLink(
            at: reportsDirectory.appendingPathComponent("link.txt"),
            withDestinationURL: rootDirectory.appendingPathComponent("outside.txt"),
        )

        let outputURL = outputDirectory.appendingPathComponent("report.zip")
        _ = try CrashReportCollector().collect(
            CrashReportRequest(gameDirectory: gameDirectory, outputURL: outputURL),
        )

        let archived = try entries(in: outputURL)
        XCTAssertTrue(archived.keys.contains("crash-reports/real.txt"))
        XCTAssertFalse(archived.keys.contains("crash-reports/link.txt"))
        XCTAssertEqual(archived.count, 1)
    }

    func testOverwritesExistingOutputArchive() throws {
        try write("old archive", to: outputDirectory.appendingPathComponent("report.zip"))
        let outputURL = outputDirectory.appendingPathComponent("report.zip")

        _ = try CrashReportCollector().collect(
            CrashReportRequest(gameDirectory: gameDirectory, outputURL: outputURL),
        )

        let archived = try entries(in: outputURL)
        XCTAssertTrue(archived.isEmpty)
    }
}
