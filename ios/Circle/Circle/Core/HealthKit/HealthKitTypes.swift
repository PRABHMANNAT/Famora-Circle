import Foundation

enum HealthMetricKind: String, CaseIterable, Codable, Hashable, Sendable {
    case steps
    case activeEnergy
    case exerciseMinutes
    case sleep
    case heartRate
    case restingHeartRate
    case heartRateVariability
    case weight
    case workouts
    case oxygenSaturation

    var displayName: String {
        switch self {
        case .steps: "Step count"
        case .activeEnergy: "Active energy"
        case .exerciseMinutes: "Exercise minutes"
        case .sleep: "Sleep analysis"
        case .heartRate: "Heart rate"
        case .restingHeartRate: "Resting heart rate"
        case .heartRateVariability: "HRV SDNN"
        case .weight: "Body mass"
        case .workouts: "Workouts"
        case .oxygenSaturation: "Oxygen saturation"
        }
    }
}

struct HealthQuantitySample: Equatable, Sendable {
    var kind: HealthMetricKind
    var value: Double
    var startDate: Date
    var endDate: Date
}

struct HealthIntervalSample: Equatable, Sendable {
    var kind: HealthMetricKind
    var startDate: Date
    var endDate: Date
}

struct HealthWorkoutSample: Equatable, Sendable {
    var startDate: Date
    var endDate: Date
}

struct HealthSampleBatch: Equatable, Sendable {
    var quantities: [HealthQuantitySample]
    var sleepIntervals: [HealthIntervalSample]
    var workouts: [HealthWorkoutSample]

    static let empty = HealthSampleBatch(quantities: [], sleepIntervals: [], workouts: [])
}

struct DailyHealthSnapshotDraft: Identifiable, Codable, Equatable, Sendable {
    var id: String { "\(personID.uuidString)-\(snapshotDate)" }
    var personID: UUID
    var snapshotDate: String
    var steps: Int?
    var activeEnergyKcal: Double?
    var exerciseMinutes: Int?
    var sleepMinutes: Int?
    var restingHeartRate: Double?
    var averageHeartRate: Double?
    var hrvMs: Double?
    var oxygenSaturationPct: Double?
    var weightKg: Double?
    var workoutsCount: Int?
    var sleepScore: Int?
    var activityScore: Int?
    var recoveryScore: Int?
    var primarySource: String
    var sourceBreakdown: [String: String]

    init(
        personID: UUID,
        snapshotDate: String,
        steps: Int? = nil,
        activeEnergyKcal: Double? = nil,
        exerciseMinutes: Int? = nil,
        sleepMinutes: Int? = nil,
        restingHeartRate: Double? = nil,
        averageHeartRate: Double? = nil,
        hrvMs: Double? = nil,
        oxygenSaturationPct: Double? = nil,
        weightKg: Double? = nil,
        workoutsCount: Int? = nil,
        sleepScore: Int? = nil,
        activityScore: Int? = nil,
        recoveryScore: Int? = nil,
        primarySource: String = "apple_health",
        sourceBreakdown: [String: String] = ["apple_health": "daily_summary"]
    ) {
        self.personID = personID
        self.snapshotDate = snapshotDate
        self.steps = steps
        self.activeEnergyKcal = activeEnergyKcal
        self.exerciseMinutes = exerciseMinutes
        self.sleepMinutes = sleepMinutes
        self.restingHeartRate = restingHeartRate
        self.averageHeartRate = averageHeartRate
        self.hrvMs = hrvMs
        self.oxygenSaturationPct = oxygenSaturationPct
        self.weightKg = weightKg
        self.workoutsCount = workoutsCount
        self.sleepScore = sleepScore
        self.activityScore = activityScore
        self.recoveryScore = recoveryScore
        self.primarySource = primarySource
        self.sourceBreakdown = sourceBreakdown
    }
}
