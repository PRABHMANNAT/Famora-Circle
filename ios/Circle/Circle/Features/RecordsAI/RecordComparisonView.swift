import SwiftUI

struct RecordComparisonView: View {
    let leftRecord: MedicalRecordAIItem
    let rightRecord: MedicalRecordAIItem

    var body: some View {
        HStack(spacing: AppSpacing.md) {
            comparisonCard(leftRecord)
            comparisonCard(rightRecord)
        }
    }

    private func comparisonCard(_ record: MedicalRecordAIItem) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            CircleIconView(name: .records, selected: true, size: 22, background: AppColor.surface)
            Text(record.title)
                .font(.headline)
                .lineLimit(2)
            Text(record.recordedOn.map(AppFormatters.shortDate) ?? "No date")
                .font(AppTypography.caption)
                .foregroundStyle(AppColor.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppSpacing.md)
        .background(AppColor.elevated)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous))
    }
}

#Preview {
    let records = MedicalRecordAIItem.previewItems(for: UUID())
    RecordComparisonView(leftRecord: records[0], rightRecord: records[1])
        .padding()
}
