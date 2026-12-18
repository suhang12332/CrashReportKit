//
//  CrashReportSavePanel.swift
//  CrashReportKit
//
//  © 2025 Swift Craft Launcher Team. All rights reserved.
//

import AppKit
import Foundation
import UniformTypeIdentifiers

/// Presents the system save panel for exporting a crash report.
@MainActor
public enum CrashReportSavePanel {
    public static func present(
        gameDirectory: URL,
        errorHandler: @escaping @MainActor (String) -> Void,
    ) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.zip]
        panel.nameFieldStringValue = "crash-report-\(gameDirectory.lastPathComponent).zip"
        panel.isExtensionHidden = false

        panel.begin { response in
            guard response == .OK, let destinationURL = panel.url else { return }

            Task { @MainActor in
                let outcome = await CrashReportExporter().export(
                    gameDirectory: gameDirectory,
                    outputURL: destinationURL,
                    processLogURL: CrashReportExporter.defaultProcessLogURL(for: gameDirectory),
                )
                if let errorDescription = outcome.errorDescription {
                    errorHandler(errorDescription)
                } else if let archiveURL = outcome.archiveURL {
                    NSWorkspace.shared.activateFileViewerSelecting([archiveURL])
                }
            }
        }
    }
}
