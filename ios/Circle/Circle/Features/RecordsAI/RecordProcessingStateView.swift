import SwiftUI

struct RecordProcessingStateView: View {
    let status: MedicalRecordIngestionStatus
    let progress: Int

    var body: some View {
        HStack(spacing: AppSpacing.md) {
            CircleIconView(name: status == .failed ? .symptom : .records, selected: true, size: 22, background: status == .failed ? AppColor.peach : AppColor.blue)
            VStack(alignment: .leading, spacing: 5) {
                Text(status.displayName)
                    .font(.headline)
                ProgressView(value: Double(progress), total: 100)
                    .tint(AppColor.ink)
                if status == .failed {
                    Text("We couldn't reliably read this document. You can still keep the original file, but questions may not work.")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColor.muted)
                }
            }
        }
        .padding(AppSpacing.md)
        .background(AppColor.elevated)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous))
    }
}

#Preview {
    RecordProcessingStateView(status: .embedding, progress: 72)
        .padding()
}
