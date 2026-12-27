import Foundation
import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    @Published var folderName: String?
    @Published var healthRequested: Bool
    @Published var autoExportOnOpen: Bool {
        didSet { UserDefaults.standard.set(autoExportOnOpen, forKey: "autoExportOnOpen") }
    }
    @Published var isRequesting = false
    @Published var isExporting = false
    @Published var isExportingHistory = false
    @Published var historyProgress: String?
    @Published var statusMessage: String?
    @Published var statusError: String?
    @Published var lastOutcome: FullExportOutcome?

    private let healthRequestedKey = "healthRequested"

    init() {
        folderName = ExportFolderStore.folderName
        healthRequested = UserDefaults.standard.bool(forKey: healthRequestedKey)
        if UserDefaults.standard.object(forKey: "autoExportOnOpen") == nil {
            autoExportOnOpen = true
        } else {
            autoExportOnOpen = UserDefaults.standard.bool(forKey: "autoExportOnOpen")
        }
    }

    var hasFolder: Bool { folderName != nil }
    var isBusy: Bool { isExporting || isExportingHistory }

    func onAppear() {
        AppDelegate.scheduleNextRefresh()
        guard autoExportOnOpen, healthRequested, hasFolder, !isBusy else { return }
        Task { await exportYesterday(showErrors: false) }
    }

    func handleFolderSelection(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            do {
                try ExportFolderStore.save(url)
                folderName = url.lastPathComponent
                statusError = nil
                statusMessage = "Folder set to \(url.lastPathComponent)."
            } catch {
                statusError = error.localizedDescription
            }
        case .failure(let error):
            if (error as NSError).code != NSUserCancelledError {
                statusError = error.localizedDescription
            }
        }
    }

    func requestHealthAccess() async {
        guard !isRequesting else { return }
        isRequesting = true
        defer { isRequesting = false }

        do {
            try await FullHealthExporter.shared.requestAuthorization()
            healthRequested = true
            UserDefaults.standard.set(true, forKey: healthRequestedKey)
            statusError = nil
            statusMessage = "Health access requested. If metrics are missing, check Settings → Health → Data Access & Devices."
            if autoExportOnOpen, hasFolder {
                await exportYesterday(showErrors: false)
            }
        } catch {
            statusError = error.localizedDescription
        }
    }

    func exportYesterday(showErrors: Bool = true) async {
        guard !isBusy else { return }
        isExporting = true
        defer { isExporting = false }

        do {
            try await FullHealthExporter.shared.requestAuthorization()
            let folder = try ExportFolderStore.resolve()
            defer { folder.stopAccessingSecurityScopedResource() }

            let day = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
            let outcome = try await FullHealthExporter.shared.export(day: day, folder: folder)
            lastOutcome = outcome
            statusError = nil
            statusMessage = "Saved \(outcome.filename) — \(outcome.summary)"
            AppDelegate.scheduleNextRefresh()
        } catch {
            statusError = showErrors ? error.localizedDescription : nil
        }
    }

    func exportFullHistory() async {
        guard !isBusy else { return }
        isExportingHistory = true
        historyProgress = "Requesting Health access…"
        defer {
            isExportingHistory = false
            historyProgress = nil
        }

        do {
            try await FullHealthExporter.shared.requestAuthorization()
            let folder = try ExportFolderStore.resolve()
            defer { folder.stopAccessingSecurityScopedResource() }

            let outcome = try await FullHealthExporter.shared.exportHistory(folder: folder) { [weak self] message in
                await MainActor.run {
                    self?.historyProgress = message
                }
            }
            statusError = nil
            statusMessage = "Full history: \(outcome.dayCount) daily notes, \(FullMarkdownRenderer.dateString(outcome.startDate)) – \(FullMarkdownRenderer.dateString(outcome.endDate))."
        } catch {
            statusError = error.localizedDescription
        }
    }
}
