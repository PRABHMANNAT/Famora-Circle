import Foundation

@MainActor
final class HealthSyncViewModel: ObservableObject {
    @Published private(set) var permissionState: HealthPermissionState = .unknown
    @Published private(set) var lastSync: Date?
    @Published private(set) var requestedCategories: [HealthMetricKind] = HealthSyncViewModel.baseCategories
    @Published private(set) var errorMessage: String?
    @Published var includeOxygenSaturation = false {
        didSet {
            requestedCategories = includeOxygenSaturation
                ? Self.baseCategories + [.oxygenSaturation]
                : Self.baseCategories
        }
    }

    private let personID: UUID
    private let provider: HealthDataProviding
    private let repository: DailyHealthSnapshotRepository
    private var calendar: Calendar

    init(
        personID: UUID,
        lastSync: Date?,
        provider: HealthDataProviding? = nil,
        repository: DailyHealthSnapshotRepository = MockDailyHealthSnapshotRepository(),
        calendar: Calendar = .current
    ) {
        self.personID = personID
        self.lastSync = lastSync
        self.provider = provider ?? HealthKitManager(personID: personID)
        self.repository = repository
        self.calendar = calendar
        self.calendar.timeZone = calendar.timeZone
    }

    func refreshAuthorizationState() async {
        let state = await provider.authorizationState()
        permissionState = Self.permissionState(from: state)
    }

    func connectAndSync() async {
        permissionState = .syncing
        errorMessage = nil

        do {
            try await provider.requestAuthorization(includeOxygenSaturation: includeOxygenSaturation)
            await refreshAuthorizationState()
            try await syncNow()
        } catch {
            errorMessage = error.localizedDescription
            permissionState = .failed(error.localizedDescription)
        }
    }

    func syncNow() async throws {
        permissionState = .syncing
        errorMessage = nil

        do {
            let endDate = Date()
            let startDate = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: endDate)) ?? endDate
            let drafts = try await provider.loadDailySnapshots(from: startDate, through: endDate, calendar: calendar)
            try await repository.upsertDailyHealthSnapshots(drafts)
            let syncedAt = Date()
            try await repository.updateAppleHealthLastSync(personID: personID, syncedAt: syncedAt)
            lastSync = syncedAt
            await refreshAuthorizationState()
        } catch {
            errorMessage = error.localizedDescription
            permissionState = .failed(error.localizedDescription)
            throw error
        }
    }

    func removeImportedAppleHealthData() async {
        errorMessage = nil

        do {
            try await repository.removeImportedAppleHealthData(personID: personID)
            lastSync = nil
        } catch {
            errorMessage = error.localizedDescription
            permissionState = .failed(error.localizedDescription)
        }
    }

    static let baseCategories: [HealthMetricKind] = [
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

    private static func permissionState(from state: HealthAuthorizationState) -> HealthPermissionState {
        switch state {
        case .unavailable:
            .unavailable
        case .notDetermined:
            .notConnected
        case .sharingDenied:
            .denied
        case .partiallyAuthorized:
            .partiallyConnected
        case .authorized:
            .connected
        }
    }
}
