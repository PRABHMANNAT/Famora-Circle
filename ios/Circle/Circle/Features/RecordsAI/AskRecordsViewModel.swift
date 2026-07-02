import Foundation

@MainActor
final class AskRecordsViewModel: ObservableObject {
    struct Message: Identifiable, Equatable {
        let id = UUID()
        var question: String
        var response: MedicalRAGResponse?
        var isLoading: Bool
    }

    @Published var scope: RecordQuestionScope = .allRecords
    @Published var selectedRecordIDs: Set<UUID> = []
    @Published var messages: [Message] = []
    @Published var draftQuestion = ""
    @Published var errorMessage: String?

    let personID: UUID
    let personName: String
    let records: [MedicalRecordAIItem]
    private let service: MedicalRecordRAGProviding

    init(
        personID: UUID,
        personName: String,
        records: [MedicalRecordAIItem],
        service: MedicalRecordRAGProviding = MedicalRecordRAGMockService()
    ) {
        self.personID = personID
        self.personName = personName
        self.records = records
        self.service = service
    }

    var selectedScopeTitle: String {
        switch scope {
        case .allRecords:
            "\(personName)'s records"
        case .latestRecord:
            "Latest report"
        case .selectedRecords:
            selectedRecordIDs.count == 2 ? "Two selected documents" : "\(selectedRecordIDs.count) selected"
        }
    }

    var suggestedQuestions: [String] {
        [
            "Summarise my latest report",
            "Find my current medications",
            "What follow-up was recommended?",
            "Show documents mentioning migraines",
            "Compare my latest two reports"
        ]
    }

    func ask(_ question: String? = nil) {
        let trimmed = (question ?? draftQuestion).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        draftQuestion = ""
        var message = Message(question: trimmed, response: nil, isLoading: true)
        messages.append(message)

        Task {
            do {
                let request = MedicalRAGRequest(
                    personID: personID,
                    question: trimmed,
                    recordIDs: recordIDsForRequest,
                    threadID: nil,
                    scope: scope,
                    timezone: TimeZone.current.identifier
                )
                let response = try await service.ask(request)
                message.response = response
                message.isLoading = false
                replaceMessage(message)
            } catch {
                errorMessage = error.localizedDescription
                message.response = MedicalRAGResponse(
                    answer: "Circle Records could not answer right now.",
                    answerStatus: .notFound,
                    citations: [],
                    limitations: [error.localizedDescription],
                    followUpQuestions: [],
                    suggestedActions: []
                )
                message.isLoading = false
                replaceMessage(message)
            }
        }
    }

    func clearScope() {
        selectedRecordIDs.removeAll()
        scope = .allRecords
    }

    func toggleRecord(_ record: MedicalRecordAIItem) {
        if selectedRecordIDs.contains(record.id) {
            selectedRecordIDs.remove(record.id)
        } else {
            selectedRecordIDs.insert(record.id)
        }

        if selectedRecordIDs.count > 2, let first = selectedRecordIDs.first {
            selectedRecordIDs.remove(first)
        }

        scope = selectedRecordIDs.isEmpty ? .allRecords : .selectedRecords
    }

    private var recordIDsForRequest: [UUID]? {
        switch scope {
        case .allRecords:
            nil
        case .latestRecord:
            records.first.map { [$0.id] }
        case .selectedRecords:
            Array(selectedRecordIDs)
        }
    }

    private func replaceMessage(_ message: Message) {
        if let index = messages.firstIndex(where: { $0.id == message.id }) {
            messages[index] = message
        }
    }
}
