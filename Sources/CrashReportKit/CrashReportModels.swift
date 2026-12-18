//
//  CrashReportModels.swift
//  CrashReportKit
//
//  © 2025 Swift Craft Launcher Team. All rights reserved.
//

import Foundation

/// Input for ``CrashReportCollector/collect(_:)``.
public struct CrashReportRequest: Sendable {
    /// The game instance directory (the process working directory).
    public var gameDirectory: URL
    /// The captured stdout/stderr log for the game process, if available.
    public var processLogURL: URL?
    /// Destination path of the zip archive.
    public var outputURL: URL

    public init(
        gameDirectory: URL,
        processLogURL: URL? = nil,
        outputURL: URL,
    ) {
        self.gameDirectory = gameDirectory
        self.processLogURL = processLogURL
        self.outputURL = outputURL
    }
}
