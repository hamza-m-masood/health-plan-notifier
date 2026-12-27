import Foundation
import HealthKit

struct MetricField: Hashable, Sendable {
    let key: String
    let unit: String
    let aggregation: String
    let category: String
    let displayName: String
}

struct QuantityMetricGroup: Sendable {
    let identifier: HKQuantityTypeIdentifier
    let fields: [MetricField]
}

struct CategoryMetricGroup: Sendable {
    let identifier: HKCategoryTypeIdentifier
    let fields: [MetricField]
}

enum MetricCatalog {
    static let quantityGroups: [QuantityMetricGroup] = [
        .init(identifier: .activeEnergyBurned, fields: [
                .init(key: "active_calories", unit: "kcal", aggregation: "cumulative", category: "Activity", displayName: "Active Energy"),
        ]),
        .init(identifier: .atrialFibrillationBurden, fields: [
                .init(key: "afib_burden_percent", unit: "percent", aggregation: "mostRecent", category: "Heart", displayName: "Atrial Fibrillation Burden"),
        ]),
        .init(identifier: .numberOfAlcoholicBeverages, fields: [
                .init(key: "alcoholic_beverages", unit: "drinks", aggregation: "cumulative", category: "Other", displayName: "Alcoholic Beverages"),
        ]),
        .init(identifier: .heartRate, fields: [
                .init(key: "average_heart_rate", unit: "bpm", aggregation: "discreteAvg", category: "Heart", displayName: "Average Heart Rate"),
                .init(key: "heart_rate_max", unit: "bpm", aggregation: "discreteMax", category: "Heart", displayName: "Maximum Heart Rate"),
                .init(key: "heart_rate_min", unit: "bpm", aggregation: "discreteMin", category: "Heart", displayName: "Minimum Heart Rate"),
        ]),
        .init(identifier: .basalBodyTemperature, fields: [
                .init(key: "basal_body_temperature", unit: "°C", aggregation: "mostRecent", category: "Vitals", displayName: "Basal Body Temperature"),
        ]),
        .init(identifier: .basalEnergyBurned, fields: [
                .init(key: "basal_calories", unit: "kcal", aggregation: "cumulative", category: "Activity", displayName: "Resting Energy"),
        ]),
        .init(identifier: .dietaryBiotin, fields: [
                .init(key: "biotin_ug", unit: "µg", aggregation: "cumulative", category: "Vitamins", displayName: "Biotin"),
        ]),
        .init(identifier: .bloodAlcoholContent, fields: [
                .init(key: "blood_alcohol_percent", unit: "percent", aggregation: "mostRecent", category: "Other", displayName: "Blood Alcohol Content"),
        ]),
        .init(identifier: .bloodGlucose, fields: [
                .init(key: "blood_glucose", unit: "mg/dL", aggregation: "discreteAvg", category: "Vitals", displayName: "Blood Glucose"),
                .init(key: "blood_glucose_avg", unit: "mg/dL", aggregation: "discreteAvg", category: "Vitals", displayName: "Blood Glucose"),
                .init(key: "blood_glucose_max", unit: "mg/dL", aggregation: "discreteAvg", category: "Vitals", displayName: "Blood Glucose"),
                .init(key: "blood_glucose_min", unit: "mg/dL", aggregation: "discreteAvg", category: "Vitals", displayName: "Blood Glucose"),
        ]),
        .init(identifier: .oxygenSaturation, fields: [
                .init(key: "blood_oxygen", unit: "percent", aggregation: "discreteAvg", category: "Respiratory", displayName: "Blood Oxygen"),
                .init(key: "blood_oxygen_avg", unit: "percent", aggregation: "discreteAvg", category: "Respiratory", displayName: "Blood Oxygen"),
                .init(key: "blood_oxygen_max", unit: "percent", aggregation: "discreteAvg", category: "Respiratory", displayName: "Blood Oxygen"),
                .init(key: "blood_oxygen_min", unit: "percent", aggregation: "discreteAvg", category: "Respiratory", displayName: "Blood Oxygen"),
        ]),
        .init(identifier: .bloodPressureDiastolic, fields: [
                .init(key: "blood_pressure_diastolic", unit: "mmHg", aggregation: "discreteAvg", category: "Vitals", displayName: "Blood Pressure (Diastolic)"),
                .init(key: "blood_pressure_diastolic_avg", unit: "mmHg", aggregation: "discreteAvg", category: "Vitals", displayName: "Blood Pressure (Diastolic)"),
                .init(key: "blood_pressure_diastolic_max", unit: "mmHg", aggregation: "discreteAvg", category: "Vitals", displayName: "Blood Pressure (Diastolic)"),
                .init(key: "blood_pressure_diastolic_min", unit: "mmHg", aggregation: "discreteAvg", category: "Vitals", displayName: "Blood Pressure (Diastolic)"),
        ]),
        .init(identifier: .bloodPressureSystolic, fields: [
                .init(key: "blood_pressure_systolic", unit: "mmHg", aggregation: "discreteAvg", category: "Vitals", displayName: "Blood Pressure (Systolic)"),
                .init(key: "blood_pressure_systolic_avg", unit: "mmHg", aggregation: "discreteAvg", category: "Vitals", displayName: "Blood Pressure (Systolic)"),
                .init(key: "blood_pressure_systolic_max", unit: "mmHg", aggregation: "discreteAvg", category: "Vitals", displayName: "Blood Pressure (Systolic)"),
                .init(key: "blood_pressure_systolic_min", unit: "mmHg", aggregation: "discreteAvg", category: "Vitals", displayName: "Blood Pressure (Systolic)"),
        ]),
        .init(identifier: .bodyMassIndex, fields: [
                .init(key: "bmi", unit: "kg/m²", aggregation: "mostRecent", category: "Body Measurements", displayName: "Body Mass Index"),
        ]),
        .init(identifier: .bodyFatPercentage, fields: [
                .init(key: "body_fat_percent", unit: "percent", aggregation: "mostRecent", category: "Body Measurements", displayName: "Body Fat Percentage"),
        ]),
        .init(identifier: .bodyTemperature, fields: [
                .init(key: "body_temperature", unit: "°C", aggregation: "discreteAvg", category: "Vitals", displayName: "Body Temperature"),
                .init(key: "body_temperature_avg", unit: "°C", aggregation: "discreteAvg", category: "Vitals", displayName: "Body Temperature"),
                .init(key: "body_temperature_max", unit: "°C", aggregation: "discreteAvg", category: "Vitals", displayName: "Body Temperature"),
                .init(key: "body_temperature_min", unit: "°C", aggregation: "discreteAvg", category: "Vitals", displayName: "Body Temperature"),
        ]),
        .init(identifier: .dietaryCaffeine, fields: [
                .init(key: "caffeine_mg", unit: "mg", aggregation: "cumulative", category: "Nutrition", displayName: "Caffeine"),
        ]),
        .init(identifier: .dietaryCalcium, fields: [
                .init(key: "calcium_mg", unit: "mg", aggregation: "cumulative", category: "Minerals", displayName: "Calcium"),
        ]),
        .init(identifier: .dietaryCarbohydrates, fields: [
                .init(key: "carbohydrates_g", unit: "g", aggregation: "cumulative", category: "Nutrition", displayName: "Carbohydrates"),
        ]),
        .init(identifier: .dietaryChloride, fields: [
                .init(key: "chloride_mg", unit: "mg", aggregation: "cumulative", category: "Minerals", displayName: "Chloride"),
        ]),
        .init(identifier: .dietaryCholesterol, fields: [
                .init(key: "cholesterol_mg", unit: "mg", aggregation: "cumulative", category: "Nutrition", displayName: "Cholesterol"),
        ]),
        .init(identifier: .dietaryChromium, fields: [
                .init(key: "chromium_ug", unit: "µg", aggregation: "cumulative", category: "Minerals", displayName: "Chromium"),
        ]),
        .init(identifier: .dietaryCopper, fields: [
                .init(key: "copper_mg", unit: "mg", aggregation: "cumulative", category: "Minerals", displayName: "Copper"),
        ]),
        .init(identifier: .cyclingCadence, fields: [
                .init(key: "cycling_cadence_rpm", unit: "rpm", aggregation: "discreteAvg", category: "Cycling", displayName: "Cycling Cadence"),
        ]),
        .init(identifier: .cyclingFunctionalThresholdPower, fields: [
                .init(key: "cycling_ftp_w", unit: "W", aggregation: "mostRecent", category: "Cycling", displayName: "Functional Threshold Power"),
        ]),
        .init(identifier: .distanceCycling, fields: [
                .init(key: "cycling_km", unit: "km", aggregation: "cumulative", category: "Cycling", displayName: "Cycling Distance"),
                .init(key: "cycling_mi", unit: "mi", aggregation: "cumulative", category: "Cycling", displayName: "Cycling Distance"),
        ]),
        .init(identifier: .cyclingPower, fields: [
                .init(key: "cycling_power_w", unit: "W", aggregation: "discreteAvg", category: "Cycling", displayName: "Cycling Power"),
        ]),
        .init(identifier: .cyclingSpeed, fields: [
                .init(key: "cycling_speed", unit: "m/s", aggregation: "discreteAvg", category: "Cycling", displayName: "Cycling Speed"),
        ]),
        .init(identifier: .dietaryEnergyConsumed, fields: [
                .init(key: "dietary_calories", unit: "kcal", aggregation: "cumulative", category: "Nutrition", displayName: "Dietary Energy"),
        ]),
        .init(identifier: .walkingDoubleSupportPercentage, fields: [
                .init(key: "double_support_percent", unit: "percent", aggregation: "discreteAvg", category: "Mobility", displayName: "Double Support Time"),
        ]),
        .init(identifier: .distanceDownhillSnowSports, fields: [
                .init(key: "downhill_snow_km", unit: "km", aggregation: "cumulative", category: "Activity", displayName: "Downhill Snow Sports Distance"),
                .init(key: "downhill_snow_mi", unit: "mi", aggregation: "cumulative", category: "Activity", displayName: "Downhill Snow Sports Distance"),
        ]),
        .init(identifier: .electrodermalActivity, fields: [
                .init(key: "electrodermal_activity", unit: "µS", aggregation: "mostRecent", category: "Vitals", displayName: "Electrodermal Activity"),
        ]),
        .init(identifier: .environmentalAudioExposure, fields: [
                .init(key: "environmental_sound_db", unit: "dB", aggregation: "discreteAvg", category: "Hearing", displayName: "Environmental Sound Level"),
        ]),
        .init(identifier: .appleExerciseTime, fields: [
                .init(key: "exercise_minutes", unit: "min", aggregation: "cumulative", category: "Activity", displayName: "Exercise Time"),
        ]),
        .init(identifier: .dietaryFatTotal, fields: [
                .init(key: "fat_g", unit: "g", aggregation: "cumulative", category: "Nutrition", displayName: "Total Fat"),
        ]),
        .init(identifier: .forcedExpiratoryVolume1, fields: [
                .init(key: "fev1_l", unit: "L", aggregation: "mostRecent", category: "Respiratory", displayName: "Forced Expiratory Volume (FEV1)"),
        ]),
        .init(identifier: .dietaryFiber, fields: [
                .init(key: "fiber_g", unit: "g", aggregation: "cumulative", category: "Nutrition", displayName: "Fiber"),
        ]),
        .init(identifier: .flightsClimbed, fields: [
                .init(key: "flights_climbed", unit: "floors", aggregation: "cumulative", category: "Activity", displayName: "Flights Climbed"),
        ]),
        .init(identifier: .dietaryFolate, fields: [
                .init(key: "folate_ug", unit: "µg", aggregation: "cumulative", category: "Vitamins", displayName: "Folate"),
        ]),
        .init(identifier: .forcedVitalCapacity, fields: [
                .init(key: "forced_vital_capacity_l", unit: "L", aggregation: "mostRecent", category: "Respiratory", displayName: "Forced Vital Capacity"),
        ]),
        .init(identifier: .headphoneAudioExposure, fields: [
                .init(key: "headphone_audio_db", unit: "dB", aggregation: "discreteAvg", category: "Hearing", displayName: "Headphone Audio Level"),
        ]),
        .init(identifier: .heartRateRecoveryOneMinute, fields: [
                .init(key: "heart_rate_recovery", unit: "bpm", aggregation: "mostRecent", category: "Heart", displayName: "Heart Rate Recovery"),
        ]),
        .init(identifier: .height, fields: [
                .init(key: "height_m", unit: "m", aggregation: "mostRecent", category: "Body Measurements", displayName: "Height"),
        ]),
        .init(identifier: .heartRateVariabilitySDNN, fields: [
                .init(key: "hrv_ms", unit: "ms", aggregation: "discreteAvg", category: "Heart", displayName: "Heart Rate Variability"),
        ]),
        .init(identifier: .inhalerUsage, fields: [
                .init(key: "inhaler_usage", unit: "uses", aggregation: "cumulative", category: "Respiratory", displayName: "Inhaler Usage"),
        ]),
        .init(identifier: .insulinDelivery, fields: [
                .init(key: "insulin_delivery_iu", unit: "IU", aggregation: "cumulative", category: "Other", displayName: "Insulin Delivery"),
        ]),
        .init(identifier: .dietaryIodine, fields: [
                .init(key: "iodine_ug", unit: "µg", aggregation: "cumulative", category: "Minerals", displayName: "Iodine"),
        ]),
        .init(identifier: .dietaryIron, fields: [
                .init(key: "iron_mg", unit: "mg", aggregation: "cumulative", category: "Minerals", displayName: "Iron"),
        ]),
        .init(identifier: .leanBodyMass, fields: [
                .init(key: "lean_body_mass_kg", unit: "kg", aggregation: "mostRecent", category: "Body Measurements", displayName: "Lean Body Mass"),
        ]),
        .init(identifier: .dietaryMagnesium, fields: [
                .init(key: "magnesium_mg", unit: "mg", aggregation: "cumulative", category: "Minerals", displayName: "Magnesium"),
        ]),
        .init(identifier: .dietaryManganese, fields: [
                .init(key: "manganese_mg", unit: "mg", aggregation: "cumulative", category: "Minerals", displayName: "Manganese"),
        ]),
        .init(identifier: .dietaryMolybdenum, fields: [
                .init(key: "molybdenum_ug", unit: "µg", aggregation: "cumulative", category: "Minerals", displayName: "Molybdenum"),
        ]),
        .init(identifier: .dietaryFatMonounsaturated, fields: [
                .init(key: "monounsaturated_fat_g", unit: "g", aggregation: "cumulative", category: "Nutrition", displayName: "Monounsaturated Fat"),
        ]),
        .init(identifier: .appleMoveTime, fields: [
                .init(key: "move_minutes", unit: "min", aggregation: "cumulative", category: "Activity", displayName: "Move Time"),
        ]),
        .init(identifier: .dietaryNiacin, fields: [
                .init(key: "niacin_mg", unit: "mg", aggregation: "cumulative", category: "Vitamins", displayName: "Niacin (B3)"),
        ]),
        .init(identifier: .numberOfTimesFallen, fields: [
                .init(key: "number_of_falls", unit: "falls", aggregation: "cumulative", category: "Other", displayName: "Number of Falls"),
        ]),
        .init(identifier: .dietaryPantothenicAcid, fields: [
                .init(key: "pantothenic_acid_mg", unit: "mg", aggregation: "cumulative", category: "Vitamins", displayName: "Pantothenic Acid (B5)"),
        ]),
        .init(identifier: .peakExpiratoryFlowRate, fields: [
                .init(key: "peak_expiratory_flow", unit: "L/min", aggregation: "mostRecent", category: "Respiratory", displayName: "Peak Expiratory Flow Rate"),
        ]),
        .init(identifier: .dietaryPhosphorus, fields: [
                .init(key: "phosphorus_mg", unit: "mg", aggregation: "cumulative", category: "Minerals", displayName: "Phosphorus"),
        ]),
        .init(identifier: .physicalEffort, fields: [
                .init(key: "physical_effort", unit: "kcal/hr/kg", aggregation: "discreteAvg", category: "Activity", displayName: "Physical Effort"),
        ]),
        .init(identifier: .dietaryFatPolyunsaturated, fields: [
                .init(key: "polyunsaturated_fat_g", unit: "g", aggregation: "cumulative", category: "Nutrition", displayName: "Polyunsaturated Fat"),
        ]),
        .init(identifier: .dietaryPotassium, fields: [
                .init(key: "potassium_mg", unit: "mg", aggregation: "cumulative", category: "Minerals", displayName: "Potassium"),
        ]),
        .init(identifier: .dietaryProtein, fields: [
                .init(key: "protein_g", unit: "g", aggregation: "cumulative", category: "Nutrition", displayName: "Protein"),
        ]),
        .init(identifier: .respiratoryRate, fields: [
                .init(key: "respiratory_rate", unit: "breaths/min", aggregation: "discreteAvg", category: "Respiratory", displayName: "Respiratory Rate"),
                .init(key: "respiratory_rate_avg", unit: "breaths/min", aggregation: "discreteAvg", category: "Respiratory", displayName: "Respiratory Rate"),
                .init(key: "respiratory_rate_max", unit: "breaths/min", aggregation: "discreteAvg", category: "Respiratory", displayName: "Respiratory Rate"),
                .init(key: "respiratory_rate_min", unit: "breaths/min", aggregation: "discreteAvg", category: "Respiratory", displayName: "Respiratory Rate"),
        ]),
        .init(identifier: .restingHeartRate, fields: [
                .init(key: "resting_heart_rate", unit: "bpm", aggregation: "mostRecent", category: "Heart", displayName: "Resting Heart Rate"),
        ]),
        .init(identifier: .dietaryRiboflavin, fields: [
                .init(key: "riboflavin_mg", unit: "mg", aggregation: "cumulative", category: "Vitamins", displayName: "Riboflavin (B2)"),
        ]),
        .init(identifier: .runningGroundContactTime, fields: [
                .init(key: "running_ground_contact_ms", unit: "ms", aggregation: "discreteAvg", category: "Mobility", displayName: "Running Ground Contact Time"),
        ]),
        .init(identifier: .runningPower, fields: [
                .init(key: "running_power_w", unit: "W", aggregation: "discreteAvg", category: "Mobility", displayName: "Running Power"),
        ]),
        .init(identifier: .runningSpeed, fields: [
                .init(key: "running_speed", unit: "m/s", aggregation: "discreteAvg", category: "Mobility", displayName: "Running Speed"),
        ]),
        .init(identifier: .runningStrideLength, fields: [
                .init(key: "running_stride_length_m", unit: "m", aggregation: "discreteAvg", category: "Mobility", displayName: "Running Stride Length"),
        ]),
        .init(identifier: .runningVerticalOscillation, fields: [
                .init(key: "running_vertical_oscillation_cm", unit: "cm", aggregation: "discreteAvg", category: "Mobility", displayName: "Running Vertical Oscillation"),
        ]),
        .init(identifier: .dietaryFatSaturated, fields: [
                .init(key: "saturated_fat_g", unit: "g", aggregation: "cumulative", category: "Nutrition", displayName: "Saturated Fat"),
        ]),
        .init(identifier: .dietarySelenium, fields: [
                .init(key: "selenium_ug", unit: "µg", aggregation: "cumulative", category: "Minerals", displayName: "Selenium"),
        ]),
        .init(identifier: .sixMinuteWalkTestDistance, fields: [
                .init(key: "six_min_walk_m", unit: "m", aggregation: "mostRecent", category: "Mobility", displayName: "Six-Minute Walk Distance"),
        ]),
        .init(identifier: .dietarySodium, fields: [
                .init(key: "sodium_mg", unit: "mg", aggregation: "cumulative", category: "Nutrition", displayName: "Sodium"),
        ]),
        .init(identifier: .stairAscentSpeed, fields: [
                .init(key: "stair_ascent_speed", unit: "m/s", aggregation: "discreteAvg", category: "Mobility", displayName: "Stair Ascent Speed"),
        ]),
        .init(identifier: .stairDescentSpeed, fields: [
                .init(key: "stair_descent_speed", unit: "m/s", aggregation: "discreteAvg", category: "Mobility", displayName: "Stair Descent Speed"),
        ]),
        .init(identifier: .appleStandTime, fields: [
                .init(key: "stand_time_minutes", unit: "min", aggregation: "cumulative", category: "Activity", displayName: "Stand Time"),
        ]),
        .init(identifier: .walkingStepLength, fields: [
                .init(key: "step_length_cm", unit: "cm", aggregation: "discreteAvg", category: "Mobility", displayName: "Walking Step Length"),
        ]),
        .init(identifier: .stepCount, fields: [
                .init(key: "steps", unit: "steps", aggregation: "cumulative", category: "Activity", displayName: "Steps"),
        ]),
        .init(identifier: .dietarySugar, fields: [
                .init(key: "sugar_g", unit: "g", aggregation: "cumulative", category: "Nutrition", displayName: "Sugar"),
        ]),
        .init(identifier: .distanceSwimming, fields: [
                .init(key: "swimming_m", unit: "m", aggregation: "cumulative", category: "Activity", displayName: "Swimming Distance"),
        ]),
        .init(identifier: .swimmingStrokeCount, fields: [
                .init(key: "swimming_strokes", unit: "strokes", aggregation: "cumulative", category: "Activity", displayName: "Swimming Strokes"),
        ]),
        .init(identifier: .dietaryThiamin, fields: [
                .init(key: "thiamin_mg", unit: "mg", aggregation: "cumulative", category: "Vitamins", displayName: "Thiamin (B1)"),
        ]),
        .init(identifier: .timeInDaylight, fields: [
                .init(key: "time_in_daylight_min", unit: "min", aggregation: "cumulative", category: "Other", displayName: "Time in Daylight"),
        ]),
        .init(identifier: .underwaterDepth, fields: [
                .init(key: "underwater_depth_m", unit: "m", aggregation: "discreteMax", category: "Other", displayName: "Underwater Depth"),
        ]),
        .init(identifier: .uvExposure, fields: [
                .init(key: "uv_exposure", unit: "", aggregation: "discreteMax", category: "Other", displayName: "UV Exposure"),
        ]),
        .init(identifier: .dietaryVitaminA, fields: [
                .init(key: "vitamin_a_ug", unit: "µg", aggregation: "cumulative", category: "Vitamins", displayName: "Vitamin A"),
        ]),
        .init(identifier: .dietaryVitaminB12, fields: [
                .init(key: "vitamin_b12_ug", unit: "µg", aggregation: "cumulative", category: "Vitamins", displayName: "Vitamin B12"),
        ]),
        .init(identifier: .dietaryVitaminB6, fields: [
                .init(key: "vitamin_b6_mg", unit: "mg", aggregation: "cumulative", category: "Vitamins", displayName: "Vitamin B6"),
        ]),
        .init(identifier: .dietaryVitaminC, fields: [
                .init(key: "vitamin_c_mg", unit: "mg", aggregation: "cumulative", category: "Vitamins", displayName: "Vitamin C"),
        ]),
        .init(identifier: .dietaryVitaminD, fields: [
                .init(key: "vitamin_d_ug", unit: "µg", aggregation: "cumulative", category: "Vitamins", displayName: "Vitamin D"),
        ]),
        .init(identifier: .dietaryVitaminE, fields: [
                .init(key: "vitamin_e_mg", unit: "mg", aggregation: "cumulative", category: "Vitamins", displayName: "Vitamin E"),
        ]),
        .init(identifier: .dietaryVitaminK, fields: [
                .init(key: "vitamin_k_ug", unit: "µg", aggregation: "cumulative", category: "Vitamins", displayName: "Vitamin K"),
        ]),
        .init(identifier: .vo2Max, fields: [
                .init(key: "vo2_max", unit: "mL/kg/min", aggregation: "mostRecent", category: "Activity", displayName: "Cardio Fitness"),
        ]),
        .init(identifier: .waistCircumference, fields: [
                .init(key: "waist_circumference_cm", unit: "cm", aggregation: "mostRecent", category: "Body Measurements", displayName: "Waist Circumference"),
        ]),
        .init(identifier: .walkingAsymmetryPercentage, fields: [
                .init(key: "walking_asymmetry_percent", unit: "percent", aggregation: "discreteAvg", category: "Mobility", displayName: "Walking Asymmetry"),
        ]),
        .init(identifier: .walkingHeartRateAverage, fields: [
                .init(key: "walking_heart_rate", unit: "bpm", aggregation: "mostRecent", category: "Heart", displayName: "Walking Heart Rate Average"),
        ]),
        .init(identifier: .distanceWalkingRunning, fields: [
                .init(key: "walking_running_km", unit: "km", aggregation: "cumulative", category: "Activity", displayName: "Walking + Running Distance"),
                .init(key: "walking_running_mi", unit: "mi", aggregation: "cumulative", category: "Activity", displayName: "Walking + Running Distance"),
        ]),
        .init(identifier: .walkingSpeed, fields: [
                .init(key: "walking_speed", unit: "m/s", aggregation: "discreteAvg", category: "Mobility", displayName: "Walking Speed"),
        ]),
        .init(identifier: .appleWalkingSteadiness, fields: [
                .init(key: "walking_steadiness_percent", unit: "percent", aggregation: "mostRecent", category: "Mobility", displayName: "Walking Steadiness"),
        ]),
        .init(identifier: .dietaryWater, fields: [
                .init(key: "water_l", unit: "L", aggregation: "cumulative", category: "Nutrition", displayName: "Water"),
        ]),
        .init(identifier: .waterTemperature, fields: [
                .init(key: "water_temperature", unit: "°C", aggregation: "mostRecent", category: "Other", displayName: "Water Temperature"),
        ]),
        .init(identifier: .bodyMass, fields: [
                .init(key: "weight_kg", unit: "kg", aggregation: "mostRecent", category: "Body Measurements", displayName: "Weight"),
        ]),
        .init(identifier: .distanceWheelchair, fields: [
                .init(key: "wheelchair_km", unit: "km", aggregation: "cumulative", category: "Activity", displayName: "Wheelchair Distance"),
                .init(key: "wheelchair_mi", unit: "mi", aggregation: "cumulative", category: "Activity", displayName: "Wheelchair Distance"),
        ]),
        .init(identifier: .pushCount, fields: [
                .init(key: "wheelchair_pushes", unit: "pushes", aggregation: "cumulative", category: "Activity", displayName: "Wheelchair Pushes"),
        ]),
        .init(identifier: .appleSleepingWristTemperature, fields: [
                .init(key: "wrist_temperature", unit: "°C", aggregation: "mostRecent", category: "Vitals", displayName: "Wrist Temperature"),
        ]),
        .init(identifier: .dietaryZinc, fields: [
                .init(key: "zinc_mg", unit: "mg", aggregation: "cumulative", category: "Minerals", displayName: "Zinc"),
        ]),
    ]

    static let categoryGroups: [CategoryMetricGroup] = [
        .init(identifier: .cervicalMucusQuality, fields: [
                .init(key: "cervical_mucus", unit: "", aggregation: "mostRecent", category: "Reproductive Health", displayName: "Cervical Mucus Quality"),
        ]),
        .init(identifier: .handwashingEvent, fields: [
                .init(key: "handwashing", unit: "events", aggregation: "count", category: "Other", displayName: "Handwashing"),
        ]),
        .init(identifier: .intermenstrualBleeding, fields: [
                .init(key: "intermenstrual_bleeding", unit: "", aggregation: "count", category: "Reproductive Health", displayName: "Spotting"),
        ]),
        .init(identifier: .menstrualFlow, fields: [
                .init(key: "menstrual_flow", unit: "", aggregation: "mostRecent", category: "Reproductive Health", displayName: "Menstrual Flow"),
        ]),
        .init(identifier: .mindfulSession, fields: [
                .init(key: "mindful_minutes", unit: "min", aggregation: "duration", category: "Mindfulness", displayName: "Mindful Minutes"),
                .init(key: "mindful_sessions", unit: "sessions", aggregation: "count", category: "Mindfulness", displayName: "Mindful Sessions"),
        ]),
        .init(identifier: .ovulationTestResult, fields: [
                .init(key: "ovulation_test", unit: "", aggregation: "mostRecent", category: "Reproductive Health", displayName: "Ovulation Test Result"),
        ]),
        .init(identifier: .sexualActivity, fields: [
                .init(key: "sexual_activity", unit: "", aggregation: "count", category: "Reproductive Health", displayName: "Sexual Activity"),
        ]),
        .init(identifier: .sleepAnalysis, fields: [
                .init(key: "sleep_awake_hours", unit: "hours", aggregation: "duration", category: "Sleep", displayName: "Awake During Sleep"),
                .init(key: "sleep_bedtime", unit: "time", aggregation: "duration", category: "Sleep", displayName: "Bedtime"),
                .init(key: "sleep_core_hours", unit: "hours", aggregation: "duration", category: "Sleep", displayName: "Core Sleep"),
                .init(key: "sleep_deep_hours", unit: "hours", aggregation: "duration", category: "Sleep", displayName: "Deep Sleep"),
                .init(key: "sleep_in_bed_hours", unit: "hours", aggregation: "duration", category: "Sleep", displayName: "Time in Bed"),
                .init(key: "sleep_rem_hours", unit: "hours", aggregation: "duration", category: "Sleep", displayName: "REM Sleep"),
                .init(key: "sleep_total_hours", unit: "hours", aggregation: "duration", category: "Sleep", displayName: "Total Sleep"),
                .init(key: "sleep_wake", unit: "time", aggregation: "duration", category: "Sleep", displayName: "Wake Time"),
        ]),
        .init(identifier: .appleStandHour, fields: [
                .init(key: "stand_hours", unit: "hours", aggregation: "count", category: "Activity", displayName: "Stand Hours"),
        ]),
        .init(identifier: .abdominalCramps, fields: [
                .init(key: "symptom_abdominal_cramps", unit: "", aggregation: "count", category: "Symptoms", displayName: "Abdominal Cramps"),
        ]),
        .init(identifier: .acne, fields: [
                .init(key: "symptom_acne", unit: "", aggregation: "count", category: "Symptoms", displayName: "Acne"),
        ]),
        .init(identifier: .appetiteChanges, fields: [
                .init(key: "symptom_appetite_changes", unit: "", aggregation: "count", category: "Symptoms", displayName: "Appetite Changes"),
        ]),
        .init(identifier: .bladderIncontinence, fields: [
                .init(key: "symptom_bladder_incontinence", unit: "", aggregation: "count", category: "Symptoms", displayName: "Bladder Incontinence"),
        ]),
        .init(identifier: .bloating, fields: [
                .init(key: "symptom_bloating", unit: "", aggregation: "count", category: "Symptoms", displayName: "Bloating"),
        ]),
        .init(identifier: .generalizedBodyAche, fields: [
                .init(key: "symptom_body_ache", unit: "", aggregation: "count", category: "Symptoms", displayName: "Generalized Body Ache"),
        ]),
        .init(identifier: .breastPain, fields: [
                .init(key: "symptom_breast_pain", unit: "", aggregation: "count", category: "Symptoms", displayName: "Breast Pain"),
        ]),
        .init(identifier: .chestTightnessOrPain, fields: [
                .init(key: "symptom_chest_pain", unit: "", aggregation: "count", category: "Symptoms", displayName: "Chest Tightness or Pain"),
        ]),
        .init(identifier: .chills, fields: [
                .init(key: "symptom_chills", unit: "", aggregation: "count", category: "Symptoms", displayName: "Chills"),
        ]),
        .init(identifier: .constipation, fields: [
                .init(key: "symptom_constipation", unit: "", aggregation: "count", category: "Symptoms", displayName: "Constipation"),
        ]),
        .init(identifier: .coughing, fields: [
                .init(key: "symptom_coughing", unit: "", aggregation: "count", category: "Symptoms", displayName: "Coughing"),
        ]),
        .init(identifier: .diarrhea, fields: [
                .init(key: "symptom_diarrhea", unit: "", aggregation: "count", category: "Symptoms", displayName: "Diarrhea"),
        ]),
        .init(identifier: .dizziness, fields: [
                .init(key: "symptom_dizziness", unit: "", aggregation: "count", category: "Symptoms", displayName: "Dizziness"),
        ]),
        .init(identifier: .drySkin, fields: [
                .init(key: "symptom_dry_skin", unit: "", aggregation: "count", category: "Symptoms", displayName: "Dry Skin"),
        ]),
        .init(identifier: .fainting, fields: [
                .init(key: "symptom_fainting", unit: "", aggregation: "count", category: "Symptoms", displayName: "Fainting"),
        ]),
        .init(identifier: .fatigue, fields: [
                .init(key: "symptom_fatigue", unit: "", aggregation: "count", category: "Symptoms", displayName: "Fatigue"),
        ]),
        .init(identifier: .fever, fields: [
                .init(key: "symptom_fever", unit: "", aggregation: "count", category: "Symptoms", displayName: "Fever"),
        ]),
        .init(identifier: .hairLoss, fields: [
                .init(key: "symptom_hair_loss", unit: "", aggregation: "count", category: "Symptoms", displayName: "Hair Loss"),
        ]),
        .init(identifier: .headache, fields: [
                .init(key: "symptom_headache", unit: "", aggregation: "count", category: "Symptoms", displayName: "Headache"),
        ]),
        .init(identifier: .heartburn, fields: [
                .init(key: "symptom_heartburn", unit: "", aggregation: "count", category: "Symptoms", displayName: "Heartburn"),
        ]),
        .init(identifier: .hotFlashes, fields: [
                .init(key: "symptom_hot_flashes", unit: "", aggregation: "count", category: "Symptoms", displayName: "Hot Flashes"),
        ]),
        .init(identifier: .lossOfSmell, fields: [
                .init(key: "symptom_loss_of_smell", unit: "", aggregation: "count", category: "Symptoms", displayName: "Loss of Smell"),
        ]),
        .init(identifier: .lossOfTaste, fields: [
                .init(key: "symptom_loss_of_taste", unit: "", aggregation: "count", category: "Symptoms", displayName: "Loss of Taste"),
        ]),
        .init(identifier: .lowerBackPain, fields: [
                .init(key: "symptom_lower_back_pain", unit: "", aggregation: "count", category: "Symptoms", displayName: "Lower Back Pain"),
        ]),
        .init(identifier: .memoryLapse, fields: [
                .init(key: "symptom_memory_lapse", unit: "", aggregation: "count", category: "Symptoms", displayName: "Memory Lapse"),
        ]),
        .init(identifier: .moodChanges, fields: [
                .init(key: "symptom_mood_changes", unit: "", aggregation: "count", category: "Symptoms", displayName: "Mood Changes"),
        ]),
        .init(identifier: .nausea, fields: [
                .init(key: "symptom_nausea", unit: "", aggregation: "count", category: "Symptoms", displayName: "Nausea"),
        ]),
        .init(identifier: .nightSweats, fields: [
                .init(key: "symptom_night_sweats", unit: "", aggregation: "count", category: "Symptoms", displayName: "Night Sweats"),
        ]),
        .init(identifier: .pelvicPain, fields: [
                .init(key: "symptom_pelvic_pain", unit: "", aggregation: "count", category: "Symptoms", displayName: "Pelvic Pain"),
        ]),
        .init(identifier: .rapidPoundingOrFlutteringHeartbeat, fields: [
                .init(key: "symptom_rapid_heartbeat", unit: "", aggregation: "count", category: "Symptoms", displayName: "Rapid/Pounding Heartbeat"),
        ]),
        .init(identifier: .runnyNose, fields: [
                .init(key: "symptom_runny_nose", unit: "", aggregation: "count", category: "Symptoms", displayName: "Runny Nose"),
        ]),
        .init(identifier: .shortnessOfBreath, fields: [
                .init(key: "symptom_shortness_of_breath", unit: "", aggregation: "count", category: "Symptoms", displayName: "Shortness of Breath"),
        ]),
        .init(identifier: .sinusCongestion, fields: [
                .init(key: "symptom_sinus_congestion", unit: "", aggregation: "count", category: "Symptoms", displayName: "Sinus Congestion"),
        ]),
        .init(identifier: .skippedHeartbeat, fields: [
                .init(key: "symptom_skipped_heartbeat", unit: "", aggregation: "count", category: "Symptoms", displayName: "Skipped Heartbeat"),
        ]),
        .init(identifier: .sleepChanges, fields: [
                .init(key: "symptom_sleep_changes", unit: "", aggregation: "count", category: "Symptoms", displayName: "Sleep Changes"),
        ]),
        .init(identifier: .soreThroat, fields: [
                .init(key: "symptom_sore_throat", unit: "", aggregation: "count", category: "Symptoms", displayName: "Sore Throat"),
        ]),
        .init(identifier: .vaginalDryness, fields: [
                .init(key: "symptom_vaginal_dryness", unit: "", aggregation: "count", category: "Symptoms", displayName: "Vaginal Dryness"),
        ]),
        .init(identifier: .vomiting, fields: [
                .init(key: "symptom_vomiting", unit: "", aggregation: "count", category: "Symptoms", displayName: "Vomiting"),
        ]),
        .init(identifier: .wheezing, fields: [
                .init(key: "symptom_wheezing", unit: "", aggregation: "count", category: "Symptoms", displayName: "Wheezing"),
        ]),
        .init(identifier: .toothbrushingEvent, fields: [
                .init(key: "toothbrushing", unit: "events", aggregation: "count", category: "Other", displayName: "Toothbrushing"),
        ]),
    ]

    static let workoutFields: [MetricField] = [
        .init(key: "workout_avg_heart_rate", unit: "bpm", aggregation: "count", category: "Workouts", displayName: "Workouts"),
        .init(key: "workout_avg_power", unit: "W", aggregation: "count", category: "Workouts", displayName: "Workouts"),
        .init(key: "workout_calories", unit: "kcal", aggregation: "count", category: "Workouts", displayName: "Workouts"),
        .init(key: "workout_count", unit: "count", aggregation: "count", category: "Workouts", displayName: "Workouts"),
        .init(key: "workout_cycling_cadence", unit: "rpm", aggregation: "count", category: "Workouts", displayName: "Workouts"),
        .init(key: "workout_distance_km", unit: "km", aggregation: "count", category: "Workouts", displayName: "Workouts"),
        .init(key: "workout_distance_mi", unit: "mi", aggregation: "count", category: "Workouts", displayName: "Workouts"),
        .init(key: "workout_max_heart_rate", unit: "bpm", aggregation: "count", category: "Workouts", displayName: "Workouts"),
        .init(key: "workout_max_power", unit: "W", aggregation: "count", category: "Workouts", displayName: "Workouts"),
        .init(key: "workout_min_heart_rate", unit: "bpm", aggregation: "count", category: "Workouts", displayName: "Workouts"),
        .init(key: "workout_minutes", unit: "min", aggregation: "count", category: "Workouts", displayName: "Workouts"),
        .init(key: "workout_running_ground_contact", unit: "ms", aggregation: "count", category: "Workouts", displayName: "Workouts"),
        .init(key: "workout_running_stride_length", unit: "m", aggregation: "count", category: "Workouts", displayName: "Workouts"),
        .init(key: "workout_running_vertical_oscillation", unit: "cm", aggregation: "count", category: "Workouts", displayName: "Workouts"),
    ]

    static let categoriesOrder: [String] = [
        "Activity",
        "Medications",
        "Heart",
        "Other",
        "Mindfulness",
        "Vitals",
        "Vitamins",
        "Respiratory",
        "Body Measurements",
        "Nutrition",
        "Minerals",
        "Reproductive Health",
        "Cycling",
        "Mobility",
        "Hearing",
        "Diagnostics",
        "Sleep",
        "Symptoms",
        "Workouts",
    ]

    static let allFields: [MetricField] = quantityGroups.flatMap(\.fields) + categoryGroups.flatMap(\.fields) + workoutFields
    static let fieldByKey: [String: MetricField] = Dictionary(uniqueKeysWithValues: allFields.map { ($0.key, $0) })
    static let planFieldKeys: [String] = ["sleep_total_hours", "resting_heart_rate", "hrv_ms", "blood_oxygen", "steps", "exercise_minutes", "walking_running_km", "vo2_max"]
}
