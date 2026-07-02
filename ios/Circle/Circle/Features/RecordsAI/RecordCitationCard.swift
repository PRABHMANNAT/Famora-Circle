import SwiftUI

struct RecordCitationCard: View {
    let citation: MedicalRAGCitation
    var onOpen: (MedicalRAGCitation) -> Void = { _ in }

    var body: some View {
        Button {
            onOpen(citation)
        } label: {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                HStack {
                    Text("[\(citation.sourceID)]")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(AppColor.ink)
                    Spacer()
                    if let page = citation.pageNumber {
                        Text(citation.pageEnd.map { "p. \(page)-\($0)" } ?? "p. \(page)")
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColor.muted)
                    }
                }
                Text(citation.recordTitle)
                    .font(.headline)
                    .foregroundStyle(AppColor.ink)
                Text([citation.documentType, citation.documentDate].compactMap { $0 }.joined(separator: " • "))
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColor.muted)
                Text(citation.excerpt)
                    .font(.subheadline)
                    .foregroundStyle(AppColor.muted)
                    .lineLimit(3)
            }
            .padding(AppSpacing.md)
            .background(AppColor.elevated)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous))
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

#Preview {
    RecordCitationCard(
        citation: MedicalRecordRAGMockService.previewCitation
    )
    .padding()
}

private extension MedicalRecordRAGMockService {
    static let previewCitation = MedicalRAGCitation(
        sourceID: "S1",
        recordID: UUID(),
        recordTitle: "Annual blood panel",
        documentDate: "2026-06-14",
        documentType: "Pathology",
        pageNumber: 2,
        pageEnd: 2,
        excerpt: "Vitamin D and blood panel values were listed in the report summary."
    )
}
