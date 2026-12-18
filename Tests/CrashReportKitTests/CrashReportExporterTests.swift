//
//  CrashReportExporterTests.swift
//  CrashReportKitTests
//
//  © 2025 Swift Craft Launcher Team. All rights reserved.
//

import CrashReportKit
import Foundation
import XCTest
import ZIPFoundation

final class CrashReportExporterTests: XCTestCase {
    private var rootDirectory: URL!
    private var gameDirectory: URL!
    private var outputDirectory: URL!

    override func setUpWithError() throws {
        rootDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("CrashReportExporterTests-\(UUID().uuidString)", isDirectory: true)
        gameDirectory = rootDirectory.appendingPathComponent("My Game", isDirectory: true)
        outputDirectory = rootDirectory.appendingPathComponent("reports", isDirectory: true)
        try FileManager.default.createDirectory(at: gameDirectory, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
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

    func testExportCollectsSourcesIntoRequestedURL() async throws {
        let processLog = rootDirectory.appendingPathComponent("process.log")
        try write("process output", to: processLog)
        try write(
            "crash report",
            to: gameDirectory.appendingPathComponent("crash-reports/crash-2024-01-01.txt"),
        )
        try write("latest log", to: gameDirectory.appendingPathComponent("logs/latest.log"))

        let outputURL = outputDirectory.appendingPathComponent("custom-report.zip")
        let outcome = await CrashReportExporter().export(
            gameDirectory: gameDirectory,
            outputURL: outputURL,
            processLogURL: processLog,
        )

        XCTAssertNil(outcome.errorDescription)
        XCTAssertEqual(outcome.archiveURL, outputURL)

        let archive = try Archive(url: outputURL, accessMode: .read)
        var archived: [String: Data] = [:]
        for entry in archive {
            var data = Data()
            _ = try archive.extract(entry) { chunk in
                data.append(chunk)
            }
            archived[entry.path] = data
        }

        XCTAssertEqual(archived["process/process.log"], Data("process output".utf8))
        XCTAssertEqual(
            archived["crash-reports/crash-2024-01-01.txt"],
            Data("crash report".utf8),
        )
        XCTAssertEqual(archived["logs/latest.log"], Data("latest log".utf8))
        XCTAssertNil(archived["manifest.json"])
    }

    func testDefaultProcessLogURLIsUnderGameLogs() {
        let url = CrashReportExporter.defaultProcessLogURL(for: gameDirectory)
        XCTAssertEqual(
            url.path,
            gameDirectory.standardizedFileURL
                .appendingPathComponent("logs/launcher/process.log")
                .path,
        )
    }

    func testExportFailureReturnsErrorDescription() async throws {
        let invalidDirectory = rootDirectory.appendingPathComponent("not-a-directory")
        try Data("file".utf8).write(to: invalidDirectory)
        let outputURL = invalidDirectory.appendingPathComponent("report.zip")

        let outcome = await CrashReportExporter().export(
            gameDirectory: gameDirectory,
            outputURL: outputURL,
        )

        XCTAssertNil(outcome.archiveURL)
        XCTAssertNotNil(outcome.errorDescription)
    }
}
