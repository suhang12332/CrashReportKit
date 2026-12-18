//
//  ProcessLogRecorderTests.swift
//  CrashReportKitTests
//
//  © 2025 Swift Craft Launcher Team. All rights reserved.
//

import CrashReportKit
import Foundation
import XCTest

final class ProcessLogRecorderTests: XCTestCase {
    private var gameDirectory: URL!

    override func setUpWithError() throws {
        gameDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("CrashReportKitTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: gameDirectory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: gameDirectory)
    }

    func testCapturesStdoutAndStderrFromProcess() throws {
        let recorder = try ProcessLogRecorder(gameDirectory: gameDirectory)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", "echo process-out; echo process-err >&2"]
        recorder.attach(to: process)

        do {
            try process.run()
            process.waitUntilExit()
        }
        recorder.finish()

        let content = try String(contentsOf: recorder.fileURL, encoding: .utf8)
        XCTAssertTrue(content.contains("process-out"))
        XCTAssertTrue(content.contains("process-err"))
        XCTAssertEqual(process.terminationStatus, 0)
        XCTAssertTrue(FileManager.default.fileExists(atPath: recorder.fileURL.path))
    }

    func testWritesRawLaunchCommand() throws {
        let recorder = try ProcessLogRecorder(gameDirectory: gameDirectory)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", "echo process-out", "--accessToken", "secret-token"]

        recorder.attach(to: process)
        recorder.finish()

        let content = try String(contentsOf: recorder.fileURL, encoding: .utf8)
        XCTAssertTrue(content.hasPrefix("/bin/sh -c echo process-out --accessToken secret-token\n"))
    }

    func testRemoveDeletesProcessLog() throws {
        let recorder = try ProcessLogRecorder(gameDirectory: gameDirectory)
        let logURL = recorder.fileURL
        XCTAssertTrue(FileManager.default.fileExists(atPath: logURL.path))

        recorder.remove()

        XCTAssertFalse(FileManager.default.fileExists(atPath: logURL.path))
    }

    func testFinishIsIdempotent() throws {
        let recorder = try ProcessLogRecorder(gameDirectory: gameDirectory)
        recorder.finish()
        recorder.finish()
        XCTAssertTrue(FileManager.default.fileExists(atPath: recorder.fileURL.path))
    }
}
