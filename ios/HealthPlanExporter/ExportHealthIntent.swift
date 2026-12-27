import AppIntents
import Foundation

struct ExportHealthIntent: AppIntent {
    static var title: LocalizedStringResource = "Export Health Data"
    static var description = IntentDescription(
        "Writes yesterday's Apple Health summary into the Obsidian folder you selected."
    )
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        do {
            let folder = try ExportFolderStore.resolve()
            defer { folder.stopAccessingSecurityScopedResource() }

            let day = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
            let outcome = try await FullHealthExporter.shared.export(day: day, folder: folder)
            return .result(dialog: "Exported \(outcome.filename) — \(outcome.summary)")
        } catch {
            return .result(dialog: "Export failed: \(error.localizedDescription)")
        }
    }
}

struct HealthPlanExporterShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ExportHealthIntent(),
            phrases: [
                "Export health data with \(.applicationName)",
                "Export my health data with \(.applicationName)",
            ],
            shortTitle: "Export Health Data",
            systemImageName: "heart.text.square"
        )
    }
}
