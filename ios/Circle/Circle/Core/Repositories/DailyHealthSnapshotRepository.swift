import Foundation

protocol DailyHealthSnapshotRepository: Sendable {
    func upsertDailyHealthSnapshots(_ drafts: [DailyHealthSnapshotDraft]) async throws
    func updateAppleHealthLastSync(personID: UUID, syncedAt: Date) async throws
    func removeImportedAppleHealthData(personID: UUID) async throws
}

struct DailyHealthSnapshotUpsert: Codable, Equatable, Sendable {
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

    enum CodingKeys: String, CodingKey {
        case personID = "person_id"
        case snapshotDate = "snapshot_date"
        case steps
        case activeEnergyKcal = "active_energy_kcal"
        case exerciseMinutes = "exercise_minutes"
        case sleepMinutes = "sleep_minutes"
        case restingHeartRate = "resting_heart_rate"
        case averageHeartRate = "average_heart_rate"
        case hrvMs = "hrv_ms"
        case oxygenSaturationPct = "oxygen_saturation_pct"
        case weightKg = "weight_kg"
        case workoutsCount = "workouts_count"
        case sleepScore = "sleep_score"
        case activityScore = "activity_score"
        case recoveryScore = "recovery_score"
        case primarySource = "primary_source"
        case sourceBreakdown = "source_breakdown"
    }

    init(_ draft: DailyHealthSnapshotDraft) {
        personID = draft.personID
        snapshotDate = draft.snapshotDate
        steps = draft.steps
        activeEnergyKcal = draft.activeEnergyKcal
        exerciseMinutes = draft.exerciseMinutes
        sleepMinutes = draft.sleepMinutes
        restingHeartRate = draft.restingHeartRate
        averageHeartRate = draft.averageHeartRate
        hrvMs = draft.hrvMs
        oxygenSaturationPct = draft.oxygenSaturationPct
        weightKg = draft.weightKg
        workoutsCount = draft.workoutsCount
        sleepScore = draft.sleepScore
        activityScore = draft.activityScore
        recoveryScore = draft.recoveryScore
        primarySource = draft.primarySource
        sourceBreakdown = draft.sourceBreakdown
    }
}

actor MockDailyHealthSnapshotRepository: DailyHealthSnapshotRepository {
    private(set) var upsertedDrafts: [DailyHealthSnapshotDraft] = []
    private(set) var lastSyncByPersonID: [UUID: Date] = [:]
    private(set) var removedAppleHealthPersonIDs: [UUID] = []

    func upsertDailyHealthSnapshots(_ drafts: [DailyHealthSnapshotDraft]) async throws {
        upsertedDrafts.append(contentsOf: drafts)
    }

    func updateAppleHealthLastSync(personID: UUID, syncedAt: Date) async throws {
        lastSyncByPersonID[personID] = syncedAt
    }

    func removeImportedAppleHealthData(personID: UUID) async throws {
        removedAppleHealthPersonIDs.append(personID)
        upsertedDrafts.removeAll { $0.personID == personID && $0.primarySource == "apple_health" }
    }
}

struct SupabaseDailyHealthSnapshotRepository: DailyHealthSnapshotRepository {
    let environment: SupabaseEnvironment

    func upsertDailyHealthSnapshots(_ drafts: [DailyHealthSnapshotDraft]) async throws {
        _ = drafts.map(DailyHealthSnapshotUpsert.init)
        throw RepositoryError.supabaseClientNotConfigured
    }

    func updateAppleHealthLastSync(personID: UUID, syncedAt: Date) async throws {
        _ = (personID, syncedAt)
        throw RepositoryError.supabaseClientNotConfigured
    }

    func removeImportedAppleHealthData(personID: UUID) async throws {
        _ = personID
        throw RepositoryError.supabaseClientNotConfigured
    }

    enum RepositoryError: LocalizedError {
        case supabaseClientNotConfigured

        var errorDescription: String? {
            "Supabase client wiring is not configured in this milestone. The repository method and upsert mapping are ready for supabase-swift."
        }
    }
}
