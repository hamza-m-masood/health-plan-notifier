import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject private var model: AppModel
    @State private var showFolderPicker = false
    @State private var showHistoryConfirm = false

    private let accent = Color(red: 0.48, green: 0.22, blue: 0.82)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    setupCard
                    exportCard
                    automationCard
                    footnote
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarHidden(true)
            .fileImporter(
                isPresented: $showFolderPicker,
                allowedContentTypes: [.folder],
                allowsMultipleSelection: false
            ) { result in
                model.handleFolderSelection(result)
            }
            .alert("Export full history?", isPresented: $showHistoryConfirm) {
                Button("Export Full History") {
                    Task { await model.exportFullHistory() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Reads every supported Health metric from 2014 to yesterday and writes one note per day into the selected folder. This can take several minutes and overwrites daily notes for days with data.")
            }
        }
        .task { model.onAppear() }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(.white.opacity(0.18))
                        .frame(width: 54, height: 54)
                    Image(systemName: "heart.text.square.fill")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(.white)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Health Plan Exporter")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                    Text("Apple Health → your Obsidian folder")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.82))
                }
            }
            Text("A small, local exporter for all the Apple Health data you want in your Obsidian vault. No account, no cloud.")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.86))
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color(red: 0.93, green: 0.31, blue: 0.48), accent],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .padding(.top, 12)
    }

    private var setupCard: some View {
        Card {
            Text("Setup")
                .font(.headline)

            Button {
                showFolderPicker = true
            } label: {
                HStack(spacing: 12) {
                    IconBadge(systemName: "folder.fill", color: .orange)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(model.folderName ?? "Choose health-data folder")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text(model.hasFolder ? "Tap to change the vault folder" : "Pick a local folder in Files (not iCloud Drive)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Divider()

            Button {
                Task { await model.requestHealthAccess() }
            } label: {
                HStack(spacing: 12) {
                    IconBadge(systemName: "heart.fill", color: .pink)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(model.healthRequested ? "Health access requested" : "Request Health access")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text(model.healthRequested ? "Re-run if you change permissions" : "All supported HealthKit metrics and workouts")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if model.isRequesting {
                        ProgressView()
                    } else {
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(model.isRequesting)

            Divider()

            Toggle(isOn: $model.autoExportOnOpen) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Export when I open the app")
                        .font(.subheadline.weight(.semibold))
                    Text("Useful after a morning unlock")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .tint(accent)
        }
    }

    private var exportCard: some View {
        Card {
            HStack {
                Text("Export")
                    .font(.headline)
                Spacer()
                Text("Yesterday")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            Button {
                Task { await model.exportYesterday() }
            } label: {
                HStack(spacing: 10) {
                    if model.isExporting {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "square.and.arrow.up")
                    }
                    Text(model.isExporting ? "Exporting…" : "Export Yesterday Now")
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(accent)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .disabled(model.isBusy)

            Button {
                showHistoryConfirm = true
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "clock.arrow.circlepath")
                    Text("Export Full History")
                        .font(.subheadline.weight(.semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }
            .buttonStyle(.bordered)
            .tint(accent)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .disabled(model.isBusy)

            if let progress = model.historyProgress {
                Label(progress, systemImage: "clock.arrow.circlepath")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let error = model.statusError {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            } else if let message = model.statusMessage {
                Label(message, systemImage: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text("Creates `YYYY-MM-DD.md` in the folder you picked. Full history reads every supported metric from 2014 to yesterday — one note per day. It can take a few minutes.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var automationCard: some View {
        Card {
            HStack(spacing: 10) {
                IconBadge(systemName: "clock.badge.checkmark.fill", color: accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Run it automatically at 07:00")
                        .font(.subheadline.weight(.semibold))
                    Text("iOS doesn’t allow exact background times; Shortcuts does.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Text("In Shortcuts, create a Personal Automation at 07:00 → Run Immediately → add the **Export Health Data** action from this app. The app also attempts a background refresh and exports when you open it.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Link(destination: URL(string: "shortcuts://")!) {
                Label("Open Shortcuts", systemImage: "arrow.up.forward.app")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.bordered)
            .tint(accent)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private var footnote: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("The iPhone must be unlocked when the export runs; Apple encrypts Health data while locked. This app is read-only and makes no network requests.")
                .font(.caption2)
                .foregroundStyle(.tertiary)
            Link("Privacy policy", destination: URL(string: "https://hamza-m-masood.github.io/health-plan-notifier/privacy.html")!)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(accent)
        }
        .padding(.horizontal, 4)
    }
}

private struct Card<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private struct IconBadge: View {
    let systemName: String
    let color: Color

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(color.opacity(0.14))
                .frame(width: 38, height: 38)
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(color)
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AppModel())
}
