import Foundation
import HealthKit

enum HealthUnits {
    /// Maps the display units used in the Health.md metric dictionary to HKUnit.
    static func unit(for string: String) -> HKUnit? {
        switch string {
        case "", "count", "steps", "floors", "drinks", "falls", "pushes", "strokes", "uses", "events", "sessions":
            return .count()
        case "percent":
            return .percent()
        case "bpm", "breaths/min", "rpm":
            return HKUnit.count().unitDivided(by: .minute())
        case "kcal":
            return .kilocalorie()
        case "min":
            return .minute()
        case "h", "hours":
            return .hour()
        case "kg":
            return HKUnit.gramUnit(with: .kilo)
        case "g":
            return .gram()
        case "mg":
            return HKUnit.gramUnit(with: .milli)
        case "µg":
            return HKUnit.gramUnit(with: .micro)
        case "m":
            return .meter()
        case "cm":
            return HKUnit.meterUnit(with: .centi)
        case "km":
            return HKUnit.meterUnit(with: .kilo)
        case "mi":
            return .mile()
        case "s", "seconds":
            return .second()
        case "ms":
            return HKUnit.secondUnit(with: .milli)
        case "L":
            return .liter()
        case "mL":
            return HKUnit.literUnit(with: .milli)
        case "L/min":
            return HKUnit.liter().unitDivided(by: .minute())
        case "m/s":
            return HKUnit.meter().unitDivided(by: .second())
        case "km/h":
            return HKUnit.meterUnit(with: .kilo).unitDivided(by: .hour())
        case "W":
            return .watt()
        case "mg/dL":
            return HKUnit(from: "mg/dL")
        case "mmHg":
            return .millimeterOfMercury()
        case "°C":
            return .degreeCelsius()
        case "°F":
            return .degreeFahrenheit()
        case "IU":
            return .internationalUnit()
        case "µS":
            return HKUnit.siemenUnit(with: .micro)
        case "dB":
            return .decibelAWeightedSoundPressureLevel()
        case "kg/m²":
            // HealthKit stores BMI as a dimensionless count.
            return .count()
        case "mL/kg/min":
            return HKUnit(from: "ml/(kg*min)")
        case "kcal/hr/kg":
            return HKUnit(from: "kcal/(kg*hr)")
        default:
            return nil
        }
    }

    /// Converts a HealthKit quantity into the display unit used by the metric
    /// dictionary. Percent is the one special case: HealthKit uses 0...1,
    /// while the notes show 0...100.
    static func displayValue(from quantity: HKQuantity, unitString: String) -> Double? {
        guard let unit = unit(for: unitString) else { return nil }
        let value = quantity.doubleValue(for: unit)
        if unitString == "percent" {
            return value * 100
        }
        return value
    }
}
