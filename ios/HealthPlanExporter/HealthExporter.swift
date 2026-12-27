import Foundation
import HealthKit

struct HealthSnapshot {
    let day: Date
    let sleepTotalHours: Double?
    let sleepDeepHours: Double?
    let sleepREMHours: Double?
    let sleepCoreHours: Double?
    let sleepAwakeHours: Double?
    let restingHeartRate: Double?
    let heartRateVariability: Double?
    let bloodOxygen: Double?
    let respiratoryRate: Double?
    let steps: Double?
    let activeCalories: Double?
    let exerciseMinutes: Double?
    let walkingRunningKm: Double?
    let vo2Max: Double?

    var hasAnyData: Bool {
        let values: [Double?] = [
            sleepTotalHours, restingHeartRate, heartRateVariability, bloodOxygen,
            respiratoryRate, steps, activeCalories, exerciseMinutes,
            walkingRunningKm, vo2Max,
        ]
        return values.contains { $0 != nil }
    }
}

struct ExportOutcome {
    let day: Date
    let filename: String
    let fileURL: URL
    let summary: String
}

actor HealthExporter {
    static let shared = HealthExporter()

    private let store = HKHealthStore()

    private static var readTypes: Set<HKObjectType> {
        var types = Set<HKObjectType>()
        types.insert(HKCategoryType(.sleepAnalysis))

        let identifiers: [HKQuantityTypeIdentifier] = [
            .restingHeartRate,
            .heartRateVariabilitySDNN,
            .oxygenSaturation,
            .respiratoryRate,
            .stepCount,
            .activeEnergyBurned,
            .appleExerciseTime,
            .distanceWalkingRunning,
            .vo2Max,
        ]
        for identifier in identifiers {
            if let type = HKObjectType.quantityType(forIdentifier: identifier) {
                types.insert(type)
            }
        }
        return types
    }

    func requestAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw ExportError.healthDataUnavailable
        }

        let store = self.store
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            store.requestAuthorization(toShare: [], read: Self.readTypes) { success, error in
                if let error {
                    continuation.resume(throwing: error)
                } else if success {
                    continuation.resume()
                } else {
                    continuation.resume(throwing: ExportError.authorizationFailed)
                }
            }
        }
    }

    /// Export one calendar day. Activity is the full local calendar day;
    /// sleep is the night leading into that day (18:00 previous day to 12:00).
    func export(day: Date, folder: URL) async throws -> ExportOutcome {
        let calendar = Calendar.current
        let dayStart = calendar.startOfDay(for: day)
        let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) ?? dayStart.addingTimeInterval(86_400)

        let sleepStart = calendar.date(byAdding: .hour, value: -6, to: dayStart) ?? dayStart
        let sleepEnd = calendar.date(byAdding: .hour, value: 12, to: dayStart) ?? dayEnd

        async let sleep = sleepTotals(from: sleepStart, to: sleepEnd)
        async let restingHR = average(.restingHeartRate, unit: HKUnit.count().unitDivided(by: .minute()), from: dayStart, to: dayEnd)
        async let hrv = average(.heartRateVariabilitySDNN, unit: .secondUnit(with: .milli), from: dayStart, to: dayEnd)
        async let spo2 = average(.oxygenSaturation, unit: .percent(), from: dayStart, to: dayEnd)
        async let respiratory = average(.respiratoryRate, unit: HKUnit.count().unitDivided(by: .minute()), from: dayStart, to: dayEnd)
        async let steps = sum(.stepCount, unit: .count(), from: dayStart, to: dayEnd)
        async let calories = sum(.activeEnergyBurned, unit: .kilocalorie(), from: dayStart, to: dayEnd)
        async let exercise = sum(.appleExerciseTime, unit: .minute(), from: dayStart, to: dayEnd)
        async let distance = sum(.distanceWalkingRunning, unit: .meter(), from: dayStart, to: dayEnd)
        async let vo2 = latest(.vo2Max, unit: HKUnit(from: "ml/kg*min"), from: calendar.date(byAdding: .day, value: -30, to: dayStart) ?? dayStart, to: dayEnd)

        let sleepResult = try await sleep
        let restingHRValue = try await restingHR
        let hrvValue = try await hrv
        let spo2Value = try await spo2
        let respiratoryValue = try await respiratory
        let stepsValue = try await steps
        let caloriesValue = try await calories
        let exerciseValue = try await exercise
        let distanceValue = try await distance
        let vo2Value = try await vo2

        let snapshot = HealthSnapshot(
            day: day,
            sleepTotalHours: sleepResult.total,
            sleepDeepHours: sleepResult.deep,
            sleepREMHours: sleepResult.rem,
            sleepCoreHours: sleepResult.core,
            sleepAwakeHours: sleepResult.awake,
            restingHeartRate: restingHRValue,
            heartRateVariability: hrvValue,
            bloodOxygen: spo2Value.map { $0 * 100 },
            respiratoryRate: respiratoryValue,
            steps: stepsValue,
            activeCalories: caloriesValue,
            exerciseMinutes: exerciseValue,
            walkingRunningKm: distanceValue.map { $0 / 1000 },
            vo2Max: vo2Value
        )

        guard snapshot.hasAnyData else {
            throw ExportError.noHealthData
        }

        let markdown = MarkdownRenderer.render(snapshot)
        let filename = "\(MarkdownRenderer.dateString(snapshot.day)).md"
        let fileURL = folder.appendingPathComponent(filename)

        do {
            try markdown.write(to: fileURL, atomically: true, encoding: .utf8)
        } catch {
            throw ExportError.writeFailed(error.localizedDescription)
        }

        return ExportOutcome(day: day, filename: filename, fileURL: fileURL, summary: MarkdownRenderer.summary(snapshot))
    }

    // MARK: - HealthKit queries

    private func sum(
        _ identifier: HKQuantityTypeIdentifier,
        unit: HKUnit,
        from start: Date,
        to end: Date
    ) async throws -> Double? {
        guard let type = HKObjectType.quantityType(forIdentifier: identifier) else { return nil }
        let predicate = HKSamplePredicate.quantitySample(
            type: type,
            predicate: HKQuery.predicateForSamples(withStart: start, end: end, options: [])
        )
        let stats = try await HKStatisticsQueryDescriptor(
            predicate: predicate,
            options: .cumulativeSum
        ).result(for: store)
        return stats?.sumQuantity()?.doubleValue(for: unit)
    }

    private func average(
        _ identifier: HKQuantityTypeIdentifier,
        unit: HKUnit,
        from start: Date,
        to end: Date
    ) async throws -> Double? {
        guard let type = HKObjectType.quantityType(forIdentifier: identifier) else { return nil }
        let predicate = HKSamplePredicate.quantitySample(
            type: type,
            predicate: HKQuery.predicateForSamples(withStart: start, end: end, options: [])
        )
        let stats = try await HKStatisticsQueryDescriptor(
            predicate: predicate,
            options: .discreteAverage
        ).result(for: store)
        return stats?.averageQuantity()?.doubleValue(for: unit)
    }

    private func latest(
        _ identifier: HKQuantityTypeIdentifier,
        unit: HKUnit,
        from start: Date,
        to end: Date
    ) async throws -> Double? {
        guard let type = HKObjectType.quantityType(forIdentifier: identifier) else { return nil }
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: [])
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: type, predicate: predicate)],
            sortDescriptors: [SortDescriptor(\.startDate, order: .forward)],
            limit: nil
        )
        let samples = try await descriptor.result(for: store)
        return samples.last?.quantity.doubleValue(for: unit)
    }

    private func sleepTotals(from start: Date, to end: Date) async throws -> (
        total: Double?, deep: Double?, rem: Double?, core: Double?, awake: Double?
    ) {
        let type = HKCategoryType(.sleepAnalysis)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: [])
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.categorySample(type: type, predicate: predicate)],
            sortDescriptors: [SortDescriptor(\.startDate, order: .forward)],
            limit: nil
        )
        let samples = try await descriptor.result(for: store)
        let range = DateInterval(start: start, end: end)

        func duration(for values: Set<HKCategoryValueSleepAnalysis>) -> Double? {
            let intervals = samples.compactMap { sample -> DateInterval? in
                guard
                    let value = HKCategoryValueSleepAnalysis(rawValue: sample.value),
                    values.contains(value)
                else { return nil }
                return DateInterval(start: sample.startDate, end: sample.endDate)
            }
            return Self.mergedDuration(intervals: intervals, clippedTo: range).map { $0 / 3600 }
        }

        return (
            total: duration(for: Set(HKCategoryValueSleepAnalysis.allAsleepValues)),
            deep: duration(for: [.asleepDeep]),
            rem: duration(for: [.asleepREM]),
            core: duration(for: [.asleepCore]),
            awake: duration(for: [.awake])
        )
    }

    private static func mergedDuration(intervals: [DateInterval], clippedTo range: DateInterval) -> TimeInterval? {
        let clipped = intervals.compactMap { interval -> DateInterval? in
            let start = max(interval.start, range.start)
            let end = min(interval.end, range.end)
            return end > start ? DateInterval(start: start, end: end) : nil
        }.sorted { $0.start < $1.start }

        guard var current = clipped.first else { return nil }
        var total: TimeInterval = 0
        for interval in clipped.dropFirst() {
            if interval.start <= current.end {
                current = DateInterval(start: current.start, end: max(current.end, interval.end))
            } else {
                total += current.duration
                current = interval
            }
        }
        return total + current.duration
    }
}

enum MarkdownRenderer {
    private static let posix = Locale(identifier: "en_US_POSIX")

    static func dateString(_ day: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = posix
        formatter.calendar = Calendar.current
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: day)
    }

    private static func format(_ value: Double, decimals: Int) -> String {
        String(format: "%.\(decimals)f", locale: posix, value)
    }

    private static func whole(_ value: Double) -> String {
        format(value, decimals: 0)
    }

    private static func sleepText(_ hours: Double) -> String {
        let minutes = Int((hours * 60).rounded())
        return "\(minutes / 60)h \(String(format: "%02d", minutes % 60))m"
    }

    static func summary(_ snapshot: HealthSnapshot) -> String {
        var parts: [String] = []
        if let sleep = snapshot.sleepTotalHours { parts.append("\(sleepText(sleep)) sleep") }
        if let steps = snapshot.steps { parts.append("\(whole(steps)) steps") }
        if let distance = snapshot.walkingRunningKm { parts.append("\(format(distance, decimals: 2)) km") }
        return parts.isEmpty ? "Health data exported" : parts.joined(separator: " · ")
    }

    static func render(_ snapshot: HealthSnapshot) -> String {
        let date = dateString(snapshot.day)
        var frontmatter: [String] = [
            "---",
            "schema: healthmd.health_data",
            "schema_version: 8",
            "date: \(date)",
            "type: health-data",
        ]

        func add(_ key: String, _ value: String?) {
            if let value { frontmatter.append("\(key): \(value)") }
        }

        add("sleep_total_hours", snapshot.sleepTotalHours.map { format($0, decimals: 2) })
        add("sleep_deep_hours", snapshot.sleepDeepHours.map { format($0, decimals: 2) })
        add("sleep_rem_hours", snapshot.sleepREMHours.map { format($0, decimals: 2) })
        add("sleep_core_hours", snapshot.sleepCoreHours.map { format($0, decimals: 2) })
        add("sleep_awake_hours", snapshot.sleepAwakeHours.map { format($0, decimals: 2) })
        add("resting_heart_rate", snapshot.restingHeartRate.map { whole($0) })
        add("hrv_ms", snapshot.heartRateVariability.map { format($0, decimals: 1) })
        add("blood_oxygen", snapshot.bloodOxygen.map { whole($0) })
        add("respiratory_rate", snapshot.respiratoryRate.map { format($0, decimals: 1) })
        add("steps", snapshot.steps.map { whole($0) })
        add("active_calories", snapshot.activeCalories.map { whole($0) })
        add("exercise_minutes", snapshot.exerciseMinutes.map { whole($0) })
        add("walking_running_km", snapshot.walkingRunningKm.map { format($0, decimals: 2) })
        add("vo2_max", snapshot.vo2Max.map { format($0, decimals: 1) })
        frontmatter.append("---")

        var body: [String] = [
            "",
            "# Health Data — \(date)",
            "",
            summary(snapshot),
            "",
            "## Sleep",
        ]
        if let sleep = snapshot.sleepTotalHours {
            body.append("- **Total:** \(sleepText(sleep))")
            if let deep = snapshot.sleepDeepHours { body.append("- **Deep:** \(sleepText(deep))") }
            if let rem = snapshot.sleepREMHours { body.append("- **REM:** \(sleepText(rem))") }
            if let core = snapshot.sleepCoreHours { body.append("- **Core:** \(sleepText(core))") }
            if let awake = snapshot.sleepAwakeHours { body.append("- **Awake:** \(sleepText(awake))") }
        } else {
            body.append("No sleep data.")
        }

        body.append("")
        body.append("## Activity")
        if let steps = snapshot.steps { body.append("- **Steps:** \(whole(steps))") }
        if let distance = snapshot.walkingRunningKm { body.append("- **Walking/Running:** \(format(distance, decimals: 2)) km") }
        if let calories = snapshot.activeCalories { body.append("- **Active Calories:** \(whole(calories)) kcal") }
        if let exercise = snapshot.exerciseMinutes { body.append("- **Exercise:** \(whole(exercise)) min") }
        if snapshot.steps == nil && snapshot.walkingRunningKm == nil && snapshot.activeCalories == nil && snapshot.exerciseMinutes == nil {
            body.append("No activity data.")
        }

        body.append("")
        body.append("## Heart")
        if let rhr = snapshot.restingHeartRate { body.append("- **Resting HR:** \(whole(rhr)) bpm") }
        if let hrv = snapshot.heartRateVariability { body.append("- **HRV:** \(format(hrv, decimals: 1)) ms") }
        if snapshot.restingHeartRate == nil && snapshot.heartRateVariability == nil {
            body.append("No heart data.")
        }

        body.append("")
        body.append("## Vitals")
        if let spo2 = snapshot.bloodOxygen { body.append("- **SpO2:** \(whole(spo2))%") }
        if let respiratory = snapshot.respiratoryRate { body.append("- **Respiratory Rate:** \(format(respiratory, decimals: 1)) breaths/min") }
        if let vo2 = snapshot.vo2Max { body.append("- **Cardio Fitness (VO2 Max):** \(format(vo2, decimals: 1)) mL/kg/min") }
        if snapshot.bloodOxygen == nil && snapshot.respiratoryRate == nil && snapshot.vo2Max == nil {
            body.append("No vital data.")
        }

        return (frontmatter + body).joined(separator: "\n") + "\n"
    }
}
