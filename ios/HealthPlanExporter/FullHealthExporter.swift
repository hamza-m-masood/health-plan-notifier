import Foundation
import HealthKit

struct WorkoutRow: Hashable, Sendable {
    let type: String
    let start: Date
    let end: Date
    let minutes: Double
    let calories: Double?
    let distanceKm: Double?
    let averageHeartRate: Double?
    let maxHeartRate: Double?
    let minHeartRate: Double?
    let averagePower: Double?
    let maxPower: Double?
    let cyclingCadence: Double?
    let runningGroundContact: Double?
    let runningStrideLength: Double?
    let runningVerticalOscillation: Double?
}

struct HealthDay: Sendable {
    let date: Date
    var metrics: [String: Double] = [:]
    var texts: [String: String] = [:]
    var workouts: [WorkoutRow] = []

    var hasData: Bool {
        !metrics.isEmpty || !texts.isEmpty || !workouts.isEmpty
    }
}

struct FullExportOutcome: Sendable {
    let day: Date
    let filename: String
    let fileURL: URL
    let summary: String
}

struct FullHistoryOutcome: Sendable {
    let dayCount: Int
    let startDate: Date
    let endDate: Date
}

actor FullHealthExporter {
    static let shared = FullHealthExporter()

    typealias ProgressHandler = @Sendable (String) async -> Void

    private let store = HKHealthStore()
    private let calendar = Calendar.current

    private static var readTypes: Set<HKObjectType> {
        var types = Set<HKObjectType>()
        for group in MetricCatalog.quantityGroups {
            if let type = HKObjectType.quantityType(forIdentifier: group.identifier) {
                types.insert(type)
            }
        }
        for group in MetricCatalog.categoryGroups {
            if let type = HKObjectType.categoryType(forIdentifier: group.identifier) {
                types.insert(type)
            }
        }
        types.insert(HKWorkoutType.workoutType())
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

    /// Export the full metric set for one calendar day.
    func export(day: Date, folder: URL) async throws -> FullExportOutcome {
        let start = calendar.startOfDay(for: day)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        let days = try await loadDays(from: start, to: end)

        guard let dayData = days[start], dayData.hasData else {
            throw ExportError.noHealthData
        }

        let markdown = FullMarkdownRenderer.render(dayData)
        let filename = "\(FullMarkdownRenderer.dateString(start)).md"
        let fileURL = folder.appendingPathComponent(filename)

        do {
            try markdown.write(to: fileURL, atomically: true, encoding: .utf8)
        } catch {
            throw ExportError.writeFailed(error.localizedDescription)
        }

        return FullExportOutcome(day: start, filename: filename, fileURL: fileURL, summary: FullMarkdownRenderer.summary(dayData))
    }

    /// Backfill everything HealthKit has from Apple Health's launch to yesterday.
    func exportHistory(folder: URL, progress: ProgressHandler? = nil) async throws -> FullHistoryOutcome {
        let end = calendar.startOfDay(for: Date())
        let start = calendar.date(from: DateComponents(year: 2014, month: 9, day: 1)) ?? end.addingTimeInterval(-86_400)
        let days = try await loadDays(from: start, to: end, progress: progress)

        guard !days.isEmpty else {
            throw ExportError.noHealthData
        }

        let sorted = days.keys.sorted()
        for (index, day) in sorted.enumerated() {
            try Task.checkCancellation()
            await progress?("Writing \(FullMarkdownRenderer.dateString(day)) (\(index + 1)/\(sorted.count))…")
            guard let dayData = days[day] else { continue }
            let markdown = FullMarkdownRenderer.render(dayData)
            let fileURL = folder.appendingPathComponent("\(FullMarkdownRenderer.dateString(day)).md")
            do {
                try markdown.write(to: fileURL, atomically: true, encoding: .utf8)
            } catch {
                throw ExportError.writeFailed(error.localizedDescription)
            }
        }

        await progress?("Wrote \(sorted.count) daily notes.")
        return FullHistoryOutcome(dayCount: sorted.count, startDate: sorted.first ?? start, endDate: sorted.last ?? end)
    }

    // MARK: - Loading

    private func loadDays(from start: Date, to end: Date, progress: ProgressHandler? = nil) async throws -> [Date: HealthDay] {
        let startDay = calendar.startOfDay(for: start)
        let endDay = calendar.startOfDay(for: end)
        guard startDay < endDay else { return [:] }

        var days: [Date: HealthDay] = [:]
        let totalSteps = MetricCatalog.quantityGroups.count + MetricCatalog.categoryGroups.count + 1
        var step = 0

        for group in MetricCatalog.quantityGroups {
            do {
                let partial = try await loadQuantityGroup(group, start: startDay, end: endDay)
                merge(partial, into: &days)
            } catch {
                // A denied or unavailable data type should not abort the rest of the export.
            }
            step += 1
            if step % 6 == 0 || step == MetricCatalog.quantityGroups.count {
                await progress?("Querying metrics \(step)/\(totalSteps)…")
            }
        }

        for group in MetricCatalog.categoryGroups {
            do {
                let partial = try await loadCategoryGroup(group, start: startDay, end: endDay)
                merge(partial, into: &days)
            } catch {
                // Skip types the user has not granted or that are unavailable.
            }
            step += 1
            if step % 6 == 0 || step == totalSteps {
                await progress?("Querying categories \(step)/\(totalSteps)…")
            }
        }

        if let workoutDays = try? await loadWorkouts(start: startDay, end: endDay) {
            merge(workoutDays, into: &days)
        }
        await progress?("Building \(days.count) daily notes…")
        return days.filter { $0.value.hasData }
    }

    private func merge(_ partial: [Date: HealthDay], into days: inout [Date: HealthDay]) {
        for (day, incoming) in partial {
            var existing = days[day] ?? HealthDay(date: day)
            existing.metrics.merge(incoming.metrics) { _, new in new }
            existing.texts.merge(incoming.texts) { _, new in new }
            existing.workouts.append(contentsOf: incoming.workouts)
            days[day] = existing
        }
    }

    private func put(_ value: Double, key: String, day: Date, into days: inout [Date: HealthDay]) {
        guard value.isFinite else { return }
        var dayData = days[day] ?? HealthDay(date: day)
        dayData.metrics[key] = value
        days[day] = dayData
    }

    private func putText(_ value: String, key: String, day: Date, into days: inout [Date: HealthDay]) {
        var dayData = days[day] ?? HealthDay(date: day)
        dayData.texts[key] = value
        days[day] = dayData
    }

    private func loadQuantityGroup(
        _ group: QuantityMetricGroup,
        start: Date,
        end: Date
    ) async throws -> [Date: HealthDay] {
        guard let type = HKObjectType.quantityType(forIdentifier: group.identifier) else { return [:] }

        var days: [Date: HealthDay] = [:]
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: [])
        let aggregations = Set(group.fields.map { $0.aggregation })

        if aggregations.contains("mostRecent") {
            let descriptor = HKSampleQueryDescriptor(
                predicates: [.quantitySample(type: type, predicate: predicate)],
                sortDescriptors: [SortDescriptor(\.startDate, order: .forward)],
                limit: nil
            )
            let samples = try await descriptor.result(for: store)
            var latest: [Date: HKQuantitySample] = [:]
            for sample in samples {
                latest[calendar.startOfDay(for: sample.startDate)] = sample
            }
            for (day, sample) in latest {
                for field in group.fields where field.aggregation == "mostRecent" {
                    if let value = HealthUnits.displayValue(from: sample.quantity, unitString: field.unit) {
                        put(value, key: field.key, day: day, into: &days)
                    }
                }
            }
        }

        for aggregation in aggregations where aggregation != "mostRecent" {
            guard let option = statisticsOption(for: aggregation) else { continue }
            let descriptor = HKStatisticsCollectionQueryDescriptor(
                predicate: .quantitySample(type: type, predicate: predicate),
                options: option,
                anchorDate: start,
                intervalComponents: DateComponents(day: 1)
            )
            let collection = try await descriptor.result(for: store)
            for statistics in collection.statistics() {
                guard let quantity = quantity(from: statistics, option: option) else { continue }
                let day = calendar.startOfDay(for: statistics.startDate)
                for field in group.fields where field.aggregation == aggregation {
                    if let value = HealthUnits.displayValue(from: quantity, unitString: field.unit) {
                        put(value, key: field.key, day: day, into: &days)
                    }
                }
            }
        }

        return days
    }

    private func statisticsOption(for aggregation: String) -> HKStatisticsOptions? {
        switch aggregation {
        case "cumulative": return .cumulativeSum
        case "discreteAvg": return .discreteAverage
        case "discreteMax": return .discreteMax
        case "discreteMin": return .discreteMin
        default: return nil
        }
    }

    private func quantity(from statistics: HKStatistics, option: HKStatisticsOptions) -> HKQuantity? {
        if option == .cumulativeSum { return statistics.sumQuantity() }
        if option == .discreteAverage { return statistics.averageQuantity() }
        if option == .discreteMax { return statistics.maximumQuantity() }
        if option == .discreteMin { return statistics.minimumQuantity() }
        return nil
    }

    // MARK: - Categories

    private func loadCategoryGroup(
        _ group: CategoryMetricGroup,
        start: Date,
        end: Date
    ) async throws -> [Date: HealthDay] {
        switch group.identifier {
        case .sleepAnalysis:
            return try await loadSleep(start: start, end: end)
        case .appleStandHour:
            return try await loadStandHours(group, start: start, end: end)
        case .mindfulSession:
            return try await loadMindful(group, start: start, end: end)
        default:
            return try await loadGenericCategory(group, start: start, end: end)
        }
    }

    private func categorySamples(
        _ identifier: HKCategoryTypeIdentifier,
        start: Date,
        end: Date
    ) async throws -> [HKCategorySample] {
        guard let type = HKObjectType.categoryType(forIdentifier: identifier) else { return [] }
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: [])
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.categorySample(type: type, predicate: predicate)],
            sortDescriptors: [SortDescriptor(\.startDate, order: .forward)],
            limit: nil
        )
        return try await descriptor.result(for: store)
    }

    private func loadGenericCategory(
        _ group: CategoryMetricGroup,
        start: Date,
        end: Date
    ) async throws -> [Date: HealthDay] {
        let samples = try await categorySamples(group.identifier, start: start, end: end)
        guard !samples.isEmpty else { return [:] }

        var days: [Date: HealthDay] = [:]
        var counts: [Date: Int] = [:]
        var latest: [Date: HKCategorySample] = [:]
        for sample in samples {
            let day = calendar.startOfDay(for: sample.startDate)
            counts[day, default: 0] += 1
            latest[day] = sample
        }

        for (day, count) in counts {
            for field in group.fields where field.aggregation != "mostRecent" {
                put(Double(count), key: field.key, day: day, into: &days)
            }
        }

        if let recentField = group.fields.first(where: { $0.aggregation == "mostRecent" }) {
            for (day, sample) in latest {
                putText(categoryLabel(sample, identifier: group.identifier), key: recentField.key, day: day, into: &days)
            }
        }

        return days
    }

    private func loadStandHours(
        _ group: CategoryMetricGroup,
        start: Date,
        end: Date
    ) async throws -> [Date: HealthDay] {
        let samples = try await categorySamples(.appleStandHour, start: start, end: end)
        var counts: [Date: Int] = [:]
        for sample in samples where sample.value == HKCategoryValueAppleStandHour.stood.rawValue {
            counts[calendar.startOfDay(for: sample.startDate), default: 0] += 1
        }
        var days: [Date: HealthDay] = [:]
        for (day, count) in counts {
            for field in group.fields {
                put(Double(count), key: field.key, day: day, into: &days)
            }
        }
        return days
    }

    private func loadMindful(
        _ group: CategoryMetricGroup,
        start: Date,
        end: Date
    ) async throws -> [Date: HealthDay] {
        let samples = try await categorySamples(.mindfulSession, start: start, end: end)
        var days: [Date: HealthDay] = [:]
        var counts: [Date: Int] = [:]
        var minutes: [Date: Double] = [:]
        for sample in samples {
            let day = calendar.startOfDay(for: sample.startDate)
            counts[day, default: 0] += 1
            minutes[day, default: 0] += sample.endDate.timeIntervalSince(sample.startDate) / 60
        }
        for (day, count) in counts {
            for field in group.fields {
                if field.aggregation == "duration" {
                    put(minutes[day] ?? 0, key: field.key, day: day, into: &days)
                } else {
                    put(Double(count), key: field.key, day: day, into: &days)
                }
            }
        }
        return days
    }

    private func loadSleep(start: Date, end: Date) async throws -> [Date: HealthDay] {
        let samples = try await categorySamples(.sleepAnalysis, start: start, end: end)
        guard !samples.isEmpty else { return [:] }

        var byDay: [Date: [HKCategorySample]] = [:]
        for sample in samples {
            let endDay = calendar.startOfDay(for: sample.endDate)
            let hour = calendar.component(.hour, from: sample.endDate)
            let day = hour >= 12
                ? (calendar.date(byAdding: .day, value: 1, to: endDay) ?? endDay)
                : endDay
            byDay[day, default: []].append(sample)
        }

        var days: [Date: HealthDay] = [:]
        let asleepValues = Set(HKCategoryValueSleepAnalysis.allAsleepValues)

        for (day, nightSamples) in byDay {
            var intervals: [HKCategoryValueSleepAnalysis: [DateInterval]] = [:]
            for sample in nightSamples {
                guard let value = HKCategoryValueSleepAnalysis(rawValue: sample.value) else { continue }
                intervals[value, default: []].append(DateInterval(start: sample.startDate, end: sample.endDate))
            }

            func hours(_ values: Set<HKCategoryValueSleepAnalysis>) -> Double? {
                let list = values.flatMap { intervals[$0] ?? [] }
                return mergedDuration(list).map { $0 / 3600 }
            }

            var dayData = HealthDay(date: day)
            if let total = hours(asleepValues) { dayData.metrics["sleep_total_hours"] = total }
            if let deep = hours([.asleepDeep]) { dayData.metrics["sleep_deep_hours"] = deep }
            if let rem = hours([.asleepREM]) { dayData.metrics["sleep_rem_hours"] = rem }
            if let core = hours([.asleepCore]) { dayData.metrics["sleep_core_hours"] = core }
            if let awake = hours([.awake]) { dayData.metrics["sleep_awake_hours"] = awake }
            if let inBed = hours([.inBed]) { dayData.metrics["sleep_in_bed_hours"] = inBed }

            let asleepIntervals = asleepValues.flatMap { intervals[$0] ?? [] }.sorted { $0.start < $1.start }
            if let first = asleepIntervals.first, let last = asleepIntervals.last {
                dayData.texts["sleep_bedtime"] = timeString(first.start)
                dayData.texts["sleep_wake"] = timeString(last.end)
            }

            days[day] = dayData
        }
        return days
    }

    private func timeString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    private func mergedDuration(_ intervals: [DateInterval]) -> TimeInterval? {
        let sorted = intervals.filter { $0.duration > 0 }.sorted { $0.start < $1.start }
        guard var current = sorted.first else { return nil }
        var total: TimeInterval = 0
        for interval in sorted.dropFirst() {
            if interval.start <= current.end {
                current = DateInterval(start: current.start, end: max(current.end, interval.end))
            } else {
                total += current.duration
                current = interval
            }
        }
        return total + current.duration
    }

    private func categoryLabel(_ sample: HKCategorySample, identifier: HKCategoryTypeIdentifier) -> String {
        switch identifier {
        case .menstrualFlow:
            switch sample.value {
            case 1: return "unspecified"
            case 2: return "light"
            case 3: return "medium"
            case 4: return "heavy"
            case 5: return "none"
            default: return "\(sample.value)"
            }
        case .cervicalMucusQuality:
            switch sample.value {
            case 1: return "dry"
            case 2: return "sticky"
            case 3: return "creamy"
            case 4: return "watery"
            case 5: return "egg white"
            default: return "\(sample.value)"
            }
        case .ovulationTestResult:
            switch sample.value {
            case 1: return "negative"
            case 2: return "LH surge"
            case 3: return "indeterminate"
            case 4: return "estrogen surge"
            default: return "\(sample.value)"
            }
        default:
            return "\(sample.value)"
        }
    }

    // MARK: - Workouts

    private func loadWorkouts(start: Date, end: Date) async throws -> [Date: HealthDay] {
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: [])
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.workout(predicate)],
            sortDescriptors: [SortDescriptor(\.startDate, order: .forward)],
            limit: nil
        )
        let workouts = try await descriptor.result(for: store)
        guard !workouts.isEmpty else { return [:] }

        var days: [Date: HealthDay] = [:]
        var rowsByDay: [Date: [WorkoutRow]] = [:]

        for workout in workouts {
            let day = calendar.startOfDay(for: workout.startDate)
            let row = makeWorkoutRow(workout)
            rowsByDay[day, default: []].append(row)
            var dayData = days[day] ?? HealthDay(date: day)
            dayData.workouts.append(row)
            days[day] = dayData
        }

        for (day, rows) in rowsByDay {
            var dayData = days[day] ?? HealthDay(date: day)
            dayData.metrics["workout_count"] = Double(rows.count)
            dayData.metrics["workout_minutes"] = rows.reduce(0) { $0 + $1.minutes }
            if let calories = sum(rows.map { $0.calories }) {
                dayData.metrics["workout_calories"] = calories
            }
            if let distanceKM = sum(rows.map { $0.distanceKm }) {
                dayData.metrics["workout_distance_km"] = distanceKM
                dayData.metrics["workout_distance_mi"] = distanceKM / 1.609344
            }
            if let avg = weightedAverage(rows.map { ($0.averageHeartRate, $0.minutes) }) {
                dayData.metrics["workout_avg_heart_rate"] = avg
            }
            if let maxHR = rows.compactMap({ $0.maxHeartRate }).max() {
                dayData.metrics["workout_max_heart_rate"] = maxHR
            }
            if let minHR = rows.compactMap({ $0.minHeartRate }).min() {
                dayData.metrics["workout_min_heart_rate"] = minHR
            }
            if let avgPower = weightedAverage(rows.map { ($0.averagePower, $0.minutes) }) {
                dayData.metrics["workout_avg_power"] = avgPower
            }
            if let maxPower = rows.compactMap({ $0.maxPower }).max() {
                dayData.metrics["workout_max_power"] = maxPower
            }
            if let cadence = weightedAverage(rows.map { ($0.cyclingCadence, $0.minutes) }) {
                dayData.metrics["workout_cycling_cadence"] = cadence
            }
            if let ground = weightedAverage(rows.map { ($0.runningGroundContact, $0.minutes) }) {
                dayData.metrics["workout_running_ground_contact"] = ground
            }
            if let stride = weightedAverage(rows.map { ($0.runningStrideLength, $0.minutes) }) {
                dayData.metrics["workout_running_stride_length"] = stride
            }
            if let oscillation = weightedAverage(rows.map { ($0.runningVerticalOscillation, $0.minutes) }) {
                dayData.metrics["workout_running_vertical_oscillation"] = oscillation
            }
            days[day] = dayData
        }
        return days
    }

    private func makeWorkoutRow(_ workout: HKWorkout) -> WorkoutRow {
        let minutes = workout.endDate.timeIntervalSince(workout.startDate) / 60
        let hr = workoutStatistics(workout, .heartRate)
        let calories = workoutStatistics(workout, .activeEnergyBurned)?.sumQuantity()?.doubleValue(for: .kilocalorie())
        let distanceTypes: [HKQuantityTypeIdentifier] = [
            .distanceWalkingRunning, .distanceCycling, .distanceSwimming, .distanceWheelchair, .distanceDownhillSnowSports,
        ]
        var distanceMeters = 0.0
        var hasDistance = false
        for id in distanceTypes {
            if let value = workoutStatistics(workout, id)?.sumQuantity()?.doubleValue(for: .meter()) {
                distanceMeters += value
                hasDistance = true
            }
        }

        let powerTypes: [HKQuantityTypeIdentifier] = [.runningPower, .cyclingPower]
        var averagePower: Double?
        var maxPower: Double?
        for id in powerTypes {
            guard let stats = workoutStatistics(workout, id) else { continue }
            if averagePower == nil {
                averagePower = stats.averageQuantity()?.doubleValue(for: .watt())
            }
            if maxPower == nil {
                maxPower = stats.maximumQuantity()?.doubleValue(for: .watt())
            }
        }

        let cadence = workoutStatistics(workout, .cyclingCadence)?.averageQuantity()?.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
        let ground = workoutStatistics(workout, .runningGroundContactTime)?.averageQuantity()?.doubleValue(for: .secondUnit(with: .milli))
        let stride = workoutStatistics(workout, .runningStrideLength)?.averageQuantity()?.doubleValue(for: .meter())
        let oscillation = workoutStatistics(workout, .runningVerticalOscillation)?.averageQuantity()?.doubleValue(for: HKUnit.meterUnit(with: .centi))

        return WorkoutRow(
            type: workoutName(workout.workoutActivityType),
            start: workout.startDate,
            end: workout.endDate,
            minutes: minutes,
            calories: calories,
            distanceKm: hasDistance ? distanceMeters / 1000 : nil,
            averageHeartRate: hr?.averageQuantity()?.doubleValue(for: HKUnit.count().unitDivided(by: .minute())),
            maxHeartRate: hr?.maximumQuantity()?.doubleValue(for: HKUnit.count().unitDivided(by: .minute())),
            minHeartRate: hr?.minimumQuantity()?.doubleValue(for: HKUnit.count().unitDivided(by: .minute())),
            averagePower: averagePower,
            maxPower: maxPower,
            cyclingCadence: cadence,
            runningGroundContact: ground,
            runningStrideLength: stride,
            runningVerticalOscillation: oscillation
        )
    }

    private func workoutStatistics(_ workout: HKWorkout, _ identifier: HKQuantityTypeIdentifier) -> HKStatistics? {
        guard let type = HKObjectType.quantityType(forIdentifier: identifier) else { return nil }
        return workout.statistics(for: type)
    }

    private func workoutName(_ type: HKWorkoutActivityType) -> String {
        switch type {
        case .running: return "Running"
        case .cycling: return "Cycling"
        case .walking: return "Walking"
        case .hiking: return "Hiking"
        case .swimming: return "Swimming"
        case .traditionalStrengthTraining: return "Strength Training"
        case .functionalStrengthTraining: return "Functional Strength Training"
        case .highIntensityIntervalTraining: return "HIIT"
        case .yoga: return "Yoga"
        case .elliptical: return "Elliptical"
        case .rowing: return "Rowing"
        case .stairClimbing: return "Stair Climbing"
        case .coreTraining: return "Core Training"
        case .pilates: return "Pilates"
        case .cardioDance: return "Cardio Dance"
        case .other: return "Other"
        default: return "Workout \(type.rawValue)"
        }
    }

    private func sum(_ values: [Double?]) -> Double? {
        let present = values.compactMap { $0 }
        return present.isEmpty ? nil : present.reduce(0, +)
    }

    private func weightedAverage(_ values: [(Double?, Double)]) -> Double? {
        let pairs: [(Double, Double)] = values.compactMap { pair in
            guard let value = pair.0, pair.1 > 0 else { return nil }
            return (value, pair.1)
        }
        let totalWeight = pairs.reduce(0) { $0 + $1.1 }
        guard totalWeight > 0 else { return nil }
        return pairs.reduce(0) { $0 + $1.0 * $1.1 } / totalWeight
    }
}

enum FullMarkdownRenderer {
    private static let posix = Locale(identifier: "en_US_POSIX")

    static func dateString(_ day: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = posix
        formatter.calendar = Calendar.current
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: day)
    }

    private static func format(_ value: Double) -> String {
        if abs(value - value.rounded()) < 0.0005 {
            return String(format: "%.0f", locale: posix, value)
        }
        if abs(value) >= 100 {
            return String(format: "%.1f", locale: posix, value)
        }
        if abs(value) >= 1 {
            return String(format: "%.2f", locale: posix, value)
        }
        return String(format: "%.3f", locale: posix, value)
    }

    private static func sleepText(_ hours: Double) -> String {
        let minutes = Int((hours * 60).rounded())
        return "\(minutes / 60)h \(String(format: "%02d", minutes % 60))m"
    }

    private static func unitLabel(_ unit: String) -> String {
        switch unit {
        case "percent": return "%"
        case "": return ""
        default: return unit
        }
    }

    static func summary(_ day: HealthDay) -> String {
        var parts: [String] = []
        if let sleep = day.metrics["sleep_total_hours"] { parts.append("\(sleepText(sleep)) sleep") }
        if let steps = day.metrics["steps"] { parts.append("\(format(steps)) steps") }
        if let distance = day.metrics["walking_running_km"] { parts.append("\(format(distance)) km") }
        if let count = day.metrics["workout_count"], count > 0 { parts.append("\(format(count)) workout\(count == 1 ? "" : "s")") }
        return parts.isEmpty ? "Health data exported" : parts.joined(separator: " · ")
    }

    static func render(_ day: HealthDay) -> String {
        let date = dateString(day.date)
        var frontmatter: [String] = [
            "---",
            "schema: healthmd.health_data",
            "schema_version: 8",
            "date: \(date)",
            "type: health-data",
        ]

        for key in day.metrics.keys.sorted() {
            if let value = day.metrics[key], value.isFinite {
                frontmatter.append("\(key): \(format(value))")
            }
        }
        for key in day.texts.keys.sorted() {
            if let value = day.texts[key] {
                let escaped = value.replacingOccurrences(of: "\"", with: "\\\"")
                frontmatter.append("\(key): \"\(escaped)\"")
            }
        }
        frontmatter.append("---")

        var body: [String] = [
            "",
            "# Health Data — \(date)",
            "",
            summary(day),
            "",
        ]

        for category in MetricCatalog.categoriesOrder where category != "Workouts" {
            let fields = MetricCatalog.allFields.filter { field in
                field.category == category && (day.metrics[field.key] != nil || day.texts[field.key] != nil)
            }
            guard !fields.isEmpty else { continue }
            body.append("## \(category)")
            for field in fields {
                if let value = day.metrics[field.key] {
                    let unit = unitLabel(field.unit)
                    body.append("- **\(field.displayName):** \(format(value))\(unit.isEmpty ? "" : " \(unit)")")
                } else if let text = day.texts[field.key] {
                    body.append("- **\(field.displayName):** \(text)")
                }
            }
            body.append("")
        }

        if !day.workouts.isEmpty {
            body.append("## Workouts")
            body.append("")
            body.append("| Time | Type | Minutes | Calories | Distance | Avg HR | Max HR |")
            body.append("|---|---|---:|---:|---:|---:|---:|")
            let formatter = DateFormatter()
            formatter.locale = posix
            formatter.timeZone = .current
            formatter.dateFormat = "HH:mm"
            for workout in day.workouts {
                let calories = workout.calories.map { format($0) } ?? "—"
                let distance = workout.distanceKm.map { "\(format($0)) km" } ?? "—"
                let avgHR = workout.averageHeartRate.map { format($0) } ?? "—"
                let maxHR = workout.maxHeartRate.map { format($0) } ?? "—"
                body.append("| \(formatter.string(from: workout.start)) | \(workout.type) | \(format(workout.minutes)) | \(calories) | \(distance) | \(avgHR) | \(maxHR) |")
            }
            body.append("")
        }

        return (frontmatter + body).joined(separator: "\n") + "\n"
    }
}
