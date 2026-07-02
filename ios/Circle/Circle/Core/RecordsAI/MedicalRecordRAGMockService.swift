import Foundation

struct MedicalRecordRAGMockService: MedicalRecordRAGProviding {
    func ask(_ request: MedicalRAGRequest) async throws -> MedicalRAGResponse {
        try await Task.sleep(for: .milliseconds(450))

        return MedicalRAGResponse(
            answer: "The latest indexed report mentions Vitamin D and routine blood markers [S1]. I couldn't find a medication change recommendation in the uploaded records.",
            answerStatus: .partiallySupported,
            citations: [
                MedicalRAGCitation(
                    sourceID: "S1",
                    recordID: request.recordIDs?.first ?? UUID(uuidString: "A7F04859-36D8-4C58-9E66-7B305DB08967")!,
                    recordTitle: "Annual blood panel",
                    documentDate: "2026-06-14",
                    documentType: "Pathology",
                    pageNumber: 2,
                    pageEnd: 2,
                    excerpt: "Vitamin D and blood panel values were listed in the report summary."
                )
            ],
            limitations: ["Preview answer from mock indexed records.", "Circle does not diagnose or recommend medication changes."],
            followUpQuestions: ["What follow-up was recommended?", "Which document mentions Vitamin D?"],
            suggestedActions: [
                MedicalRAGSuggestedAction(type: .openRecord, label: "Open Annual blood panel", recordID: request.recordIDs?.first, pageNumber: 2)
            ]
        )
    }
}
