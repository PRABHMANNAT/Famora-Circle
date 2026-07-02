import SwiftUI

struct RecordScopePicker: View {
    @ObservedObject var viewModel: AskRecordsViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                Picker("Scope", selection: $viewModel.scope) {
                    ForEach(RecordQuestionScope.allCases, id: \.self) { scope in
                        Text(scope.title).tag(scope)
                    }
                }
                .pickerStyle(.segmented)

                Button("Clear") {
                    viewModel.clearScope()
                }
                .font(.subheadline.weight(.bold))
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: AppSpacing.sm) {
                    ForEach(viewModel.records) { record in
                        Button {
                            viewModel.toggleRecord(record)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(record.title)
                                    .font(.caption.weight(.bold))
                                    .lineLimit(1)
                                Text(record.ingestionStatus.displayName)
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(AppColor.muted)
                            }
                            .padding(AppSpacing.sm)
                            .frame(width: 156, alignment: .leading)
                            .background(viewModel.selectedRecordIDs.contains(record.id) ? AppColor.lavender : AppColor.elevated)
                            .clipShape(RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous))
                        }
                        .buttonStyle(ScaleButtonStyle())
                    }
                }
            }
        }
    }
}

#Preview {
    RecordScopePicker(
        viewModel: AskRecordsViewModel(
            personID: FamilyMember.previewHousehold[0].id,
            personName: "Adhiraj",
            records: MedicalRecordAIItem.previewItems(for: FamilyMember.previewHousehold[0].id)
        )
    )
    .padding()
}
