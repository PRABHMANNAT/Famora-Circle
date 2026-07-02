import Foundation

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var members: [FamilyMember]
    @Published var selectedMember: FamilyMember
    @Published var isLoading = false
    @Published var errorMessage: String?

    init(members: [FamilyMember] = FamilyMember.previewHousehold) {
        self.members = members
        self.selectedMember = members.first ?? FamilyMember.previewHousehold[0]
    }

    var currentUser: FamilyMember {
        members.first(where: \.isCurrentUser) ?? selectedMember
    }

    var householdSummary: String {
        let average = members.map(\.snapshot.recoveryScore).reduce(0, +) / max(members.count, 1)
        if average >= 80 {
            return "The household is in good shape today, with steady recovery and no urgent check-ins."
        } else if average >= 70 {
            return "The household looks mostly steady. A light check-in may help keep everyone aligned."
        } else {
            return "A few signals are lower than usual. Consider checking in with the family today."
        }
    }

    var recentUpdates: [UpdateItem] {
        members.flatMap(\.updates).prefix(5).map { $0 }
    }

    func refresh() async {
        isLoading = true
        errorMessage = nil
        try? await Task.sleep(for: .milliseconds(450))
        isLoading = false
    }
}
