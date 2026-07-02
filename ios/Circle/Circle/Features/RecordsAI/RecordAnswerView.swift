import SwiftUI

struct RecordAnswerView: View {
    let response: MedicalRAGResponse

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            CircleChatBubble(text: response.answer, isUser: false)

            if !response.citations.isEmpty {
                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    CircleSectionHeader(title: "Sources")
                    ForEach(response.citations) { citation in
                        RecordCitationCard(citation: citation)
                    }
                }
            }

            if !response.limitations.isEmpty {
                Text(response.limitations.joined(separator: " "))
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColor.muted)
            }
        }
    }
}

#Preview {
    RecordAnswerView(
        response: MedicalRAGResponse(
            answer: "The report mentions Vitamin D [S1].",
            answerStatus: .supported,
            citations: [MedicalRecordRAGMockService.previewCitationForPreview],
            limitations: ["Preview only."],
            followUpQuestions: [],
            suggestedActions: []
        )
    )
    .padding()
}

private extension MedicalRecordRAGMockService {
    static let previewCitationForPreview = MedicalRAGCitation(
        sourceID: "S1",
        recordID: UUID(),
        recordTitle: "Annual blood panel",
        documentDate: "2026-06-14",
        documentType: "Pathology",
        pageNumber: 2,
        pageEnd: 2,
        excerpt: "Vitamin D and blood panel values were listed."
    )
}
