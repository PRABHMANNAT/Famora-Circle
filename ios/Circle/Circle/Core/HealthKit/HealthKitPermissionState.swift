import Foundation

enum HealthAuthorizationState: Equatable, Sendable {
    case unavailable
    case notDetermined
    case sharingDenied
    case partiallyAuthorized(granted: Set<HealthMetricKind>, denied: Set<HealthMetricKind>)
    case authorized(granted: Set<HealthMetricKind>)

    var isConnected: Bool {
        switch self {
        case .authorized, .partiallyAuthorized:
            true
        case .unavailable, .notDetermined, .sharingDenied:
            false
        }
    }
}

enum HealthPermissionState: Equatable, Sendable {
    case unknown
    case unavailable
    case notConnected
    case connected
    case partiallyConnected
    case denied
    case syncing
    case failed(String)

    var title: String {
        switch self {
        case .unknown: "Checking Apple Health"
        case .unavailable: "Apple Health unavailable"
        case .notConnected: "Not connected"
        case .connected: "Connected"
        case .partiallyConnected: "Partially connected"
        case .denied: "Permission needs review"
        case .syncing: "Syncing"
        case .failed: "Sync failed"
        }
    }
}
