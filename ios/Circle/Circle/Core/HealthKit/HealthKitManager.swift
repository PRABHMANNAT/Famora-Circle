import Foundation
import HealthKit

protocol HealthDataProviding: Sendable {
    func authorizationState() async -> HealthAuthorizationState
    func requestAuthorization(includeOxygenSaturation: Bool) async throws
    func loadDailySnapshots(
        from startDate: Date,
        through endDate: Date,
        calendar: Calendar
    ) async throws -> [DailyHealthSnapshotDraft]
}

actor HealthKitManager: HealthDataProviding {
    private let store = HKHealthStore()
    private let personID: UUID

    init(personID: UUID) {
        self.personID = personID
    }

    var isHealthDataAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    func authorizationState() async -> HealthAuthorizationState {
        guard isHealthDataAvailable else {
            return .unavailable
        }

        let requestStatus = await authorizationRequestStatus(includeOxygenSaturation: false)
        switch requestStatus {
        case .shouldRequest, .unknown:
            return .notDetermined
        case .unnecessary:
            return .authorized(granted: Set(grantedKinds))
        @unknown default:
            return .notDetermined
        }
    }

    private func authorizationRequestStatus(includeOxygenSaturation: Bool) async -> HKAuthorizationRequestStatus {
        await withCheckedContinuation { continuation in
            store.getRequestStatusForAuthorization(
                toShare: [],
                read: Self.readTypes(includeOxygenSaturation: includeOxygenSaturation)
            ) { status, _ in
                continuation.resume(returning: status)
            }
        }
    }

    func requestAuthorization(includeOxygenSaturation: Bool = false) async throws {
        guard isHealthDataAvailable else {
            throw HealthKitError.notAvailable
        }

        try await store.requestAuthorization(toShare: [], read: Self.readTypes(includeOxygenSaturation: includeOxygenSaturation))
    }

    func loadDailySnapshots(
        from startDate: Date,
        through endDate: Date,
        calendar: Calendar
    ) async throws -> [DailyHealthSnapshotDraft] {
        guard isHealthDataAvailable else {
            throw HealthKitError.notAvailable
        }

        async let steps = quantitySamples(for: .steps, from: startDate, through: endDate)
        async let activeEnergy = quantitySamples(for: .activeEnergy, from: startDate, through: endDate)
        async let exercise = quantitySamples(for: .exerciseMinutes, from: startDate, through: endDate)
        async let heartRate = quantitySamples(for: .heartRate, from: startDate, through: endDate)
        async let restingHeartRate = quantitySamples(for: .restingHeartRate, from: startDate, through: endDate)
        async let hrv = quantitySamples(for: .heartRateVariability, from: startDate, through: endDate)
        async let weight = quantitySamples(for: .weight, from: startDate, through: endDate)
        async let sleep = sleepSamples(from: startDate, through: endDate)
        async let workouts = workoutSamples(from: startDate, through: endDate)

        let batch = HealthSampleBatch(
            quantities: try await steps + activeEnergy + exercise + heartRate + restingHeartRate + hrv + weight,
            sleepIntervals: try await sleep,
            workouts: try await workouts
        )

        return HealthKitAggregator(calendar: calendar)
            .aggregate(personID: personID, from: startDate, through: endDate, calendar: calendar, samples: batch)
    }

    private func quantitySamples(
        for kind: HealthMetricKind,
        from startDate: Date,
        through endDate: Date
    ) async throws -> [HealthQuantitySample] {
        guard let quantityType = Self.quantityType(for: kind), let unit = Self.unit(for: kind) else {
            return []
        }

        let predicate = HKQuery.predicateForSamples(
            withStart: startDate,
            end: endDate,
            options: []
        )

        return try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: quantityType,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: nil
            ) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                let mapped = (samples as? [HKQuantitySample] ?? []).map { sample in
                    HealthQuantitySample(
                        kind: kind,
                        value: sample.quantity.doubleValue(for: unit),
                        startDate: sample.startDate,
                        endDate: sample.endDate
                    )
                }
                continuation.resume(returning: mapped)
            }
            store.execute(query)
        }
    }

    private func sleepSamples(from startDate: Date, through endDate: Date) async throws -> [HealthIntervalSample] {
        guard let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else {
            return []
        }

        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: [])

        return try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: sleepType,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: nil
            ) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                let asleepValues: Set<Int> = [
                    HKCategoryValueSleepAnalysis.asleepCore.rawValue,
                    HKCategoryValueSleepAnalysis.asleepDeep.rawValue,
                    HKCategoryValueSleepAnalysis.asleepREM.rawValue,
                    HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue
                ]

                let mapped = (samples as? [HKCategorySample] ?? [])
                    .filter { asleepValues.contains($0.value) }
                    .map {
                        HealthIntervalSample(kind: .sleep, startDate: $0.startDate, endDate: $0.endDate)
                    }
                continuation.resume(returning: mapped)
            }
            store.execute(query)
        }
    }

    private func workoutSamples(from startDate: Date, through endDate: Date) async throws -> [HealthWorkoutSample] {
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: [])

        return try await withCheckedThrowingContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: HKWorkoutType.workoutType(),
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: nil
            ) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                let mapped = (samples as? [HKWorkout] ?? []).map {
                    HealthWorkoutSample(startDate: $0.startDate, endDate: $0.endDate)
                }
                continuation.resume(returning: mapped)
            }
            store.execute(query)
        }
    }

    private static let baseMetricKinds: [HealthMetricKind] = [
        .steps,
        .activeEnergy,
        .exerciseMinutes,
        .sleep,
        .heartRate,
        .restingHeartRate,
        .heartRateVariability,
        .weight,
        .workouts
    ]

    private var grantedKinds: Set<HealthMetricKind> {
        Set(Self.baseMetricKinds)
    }

    private static func readTypes(includeOxygenSaturation: Bool) -> Set<HKObjectType> {
        var types = Set(baseMetricKinds.compactMap(objectType(for:)))
        if includeOxygenSaturation, let oxygenType = objectType(for: .oxygenSaturation) {
            types.insert(oxygenType)
        }
        return types
    }

    private static func objectType(for kind: HealthMetricKind) -> HKObjectType? {
        switch kind {
        case .sleep:
            HKObjectType.categoryType(forIdentifier: .sleepAnalysis)
        case .workouts:
            HKWorkoutType.workoutType()
        default:
            quantityType(for: kind)
        }
    }

    private static func quantityType(for kind: HealthMetricKind) -> HKQuantityType? {
        switch kind {
        case .steps:
            HKObjectType.quantityType(forIdentifier: .stepCount)
        case .activeEnergy:
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)
        case .exerciseMinutes:
            HKObjectType.quantityType(forIdentifier: .appleExerciseTime)
        case .heartRate:
            HKObjectType.quantityType(forIdentifier: .heartRate)
        case .restingHeartRate:
            HKObjectType.quantityType(forIdentifier: .restingHeartRate)
        case .heartRateVariability:
            HKObjectType.quantityType(forIdentifier: .heartRateVariabilitySDNN)
        case .weight:
            HKObjectType.quantityType(forIdentifier: .bodyMass)
        case .oxygenSaturation:
            HKObjectType.quantityType(forIdentifier: .oxygenSaturation)
        case .sleep, .workouts:
            nil
        }
    }

    private static func unit(for kind: HealthMetricKind) -> HKUnit? {
        switch kind {
        case .steps, .workouts:
            .count()
        case .activeEnergy:
            .kilocalorie()
        case .exerciseMinutes:
            .minute()
        case .heartRate, .restingHeartRate:
            HKUnit.count().unitDivided(by: .minute())
        case .heartRateVariability:
            .secondUnit(with: .milli)
        case .weight:
            .gramUnit(with: .kilo)
        case .oxygenSaturation:
            .percent()
        case .sleep:
            nil
        }
    }

    enum HealthKitError: LocalizedError {
        case notAvailable

        var errorDescription: String? {
            "Apple Health is not available on this device."
        }
    }
}
