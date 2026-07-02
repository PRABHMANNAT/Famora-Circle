import SwiftUI

struct MedicalRecordViewer: View {
    let record: MedicalRecordAIItem
    let pageNumber: Int?

    var body: some View {
        CircleScreenContainer {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                Text(record.title)
                    .font(AppTypography.title)
                Text(pageNumber.map { "Opening page \($0) when supported." } ?? "Original file preview")
                    .font(AppTypography.body)
                    .foregroundStyle(AppColor.muted)
                CircleEmptyState(
                    title: "Private file viewer",
                    message: "Live viewing requests a fresh signed URL after access is verified. This local build uses preview data.",
                    icon: .records
                )
            }
        }
    }
}

#Preview {
    MedicalRecordViewer(record: MedicalRecordAIItem.previewItems(for: UUID())[0], pageNumber: 2)
}
