import Foundation

@MainActor
final class SessionStore: ObservableObject {
    enum State: Equatable {
        case restoring
        case signedOut
        case signedIn(userID: UUID)
    }

    @Published private(set) var state: State = .signedIn(userID: UUID(uuidString: "1D89F839-7F60-4F11-850F-8270C058C517")!)

    func restoreSession() async {
        state = .signedIn(userID: UUID(uuidString: "1D89F839-7F60-4F11-850F-8270C058C517")!)
    }

    func signOut() {
        state = .signedOut
    }
}
