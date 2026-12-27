import BackgroundTasks
import Foundation
import HealthKit
import UIKit

final class AppDelegate: NSObject, UIApplicationDelegate {
    static let refreshIdentifier = "dev.hamzamasood.healthplanexporter.refresh"

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: Self.refreshIdentifier, using: nil) { task in
            guard let refreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            self.handleAppRefresh(refreshTask)
        }
        return true
    }

    func applicationDidEnterBackground(_ application: UIApplication) {
        Self.scheduleNextRefresh()
    }

    static func scheduleNextRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: refreshIdentifier)
        request.earliestBeginDate = nextRefreshDate()
        do {
            try BGTaskScheduler.shared.submit(request)
        } catch {
            // Best-effort scheduling. The app still exports on open and via the Shortcut intent.
            print("Could not schedule background refresh: \(error.localizedDescription)")
        }
    }

    private static func nextRefreshDate(now: Date = Date(), calendar: Calendar = .current) -> Date {
        let startOfToday = calendar.startOfDay(for: now)
        let todaySeven = calendar.date(bySettingHour: 7, minute: 0, second: 0, of: startOfToday) ?? startOfToday
        if now < todaySeven {
            return todaySeven
        }
        return calendar.date(byAdding: .day, value: 1, to: todaySeven) ?? todaySeven.addingTimeInterval(86_400)
    }

    private func handleAppRefresh(_ task: BGAppRefreshTask) {
        Self.scheduleNextRefresh()

        let work = Task {
            do {
                let folder = try ExportFolderStore.resolve()
                defer { folder.stopAccessingSecurityScopedResource() }
                let day = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
                _ = try await FullHealthExporter.shared.export(day: day, folder: folder)
                task.setTaskCompleted(success: true)
            } catch {
                task.setTaskCompleted(success: false)
            }
        }

        task.expirationHandler = {
            work.cancel()
        }
    }
}
