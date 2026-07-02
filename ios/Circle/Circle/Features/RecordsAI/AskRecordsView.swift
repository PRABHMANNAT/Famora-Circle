import SwiftUI

struct AskRecordsView: View {
    @StateObject var viewModel: AskRecordsViewModel

    init(member: FamilyMember, records: [MedicalRecordAIItem]? = nil) {
        let items = records ?? MedicalRecordAIItem.previewItems(for: member.id)
        _viewModel = StateObject(
            wrappedValue: AskRecordsViewModel(personID: member.id, personName: member.shortName, records: items)
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            CircleScreenContainer(bottomPadding: 126) {
                header
                RecordScopePicker(viewModel: viewModel)
                suggestions
                conversation
                disclaimer
            }

            CircleChatComposer(text: $viewModel.draftQuestion, placeholder: "Ask something about these records...") {
                viewModel.ask()
            }
            .padding(.horizontal, AppSpacing.lg)
            .padding(.bottom, AppSpacing.md)
            .background(AppColor.canvas)
        }
        .background(AppColor.canvas.ignoresSafeArea())
        .navigationTitle("Ask Records")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: AppSpacing.s) {
            Text("Ask your records")
                .font(AppTypography.title)
            Text("Scope: \(viewModel.selectedScopeTitle)")
                .font(AppTypography.body)
                .foregroundStyle(AppColor.muted)
        }
    }

    private var suggestions: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            CircleSectionHeader(title: "Try asking")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: AppSpacing.sm) {
                    ForEach(viewModel.suggestedQuestions, id: \.self) { question in
                        Button(question) {
                            CircleHaptics.light()
                            viewModel.ask(question)
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppColor.ink)
                        .padding(.horizontal, AppSpacing.md)
                        .padding(.vertical, AppSpacing.sm)
                        .background(AppColor.elevated)
                        .clipShape(Capsule())
                    }
                }
            }
        }
    }

    private var conversation: some View {
        VStack(spacing: AppSpacing.md) {
            if viewModel.messages.isEmpty {
                CircleEmptyState(
                    title: "No record questions yet",
                    message: "Ask only after choosing a records scope. Circle will cite the uploaded source documents it used.",
                    icon: .circleAI
                )
            } else {
                ForEach(viewModel.messages) { message in
                    VStack(alignment: .leading, spacing: AppSpacing.md) {
                        CircleChatBubble(text: message.question, isUser: true)
                        if message.isLoading {
                            RecordProcessingStateView(status: .embedding, progress: 80)
                        } else if let response = message.response {
                            RecordAnswerView(response: response)
                        }
                    }
                }
            }
        }
    }

    private var disclaimer: some View {
        Text("Circle answers only from indexed records you can currently access. It does not diagnose, prescribe or interpret raw medical images.")
            .font(AppTypography.caption)
            .foregroundStyle(AppColor.muted)
            .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview {
    NavigationStack {
        AskRecordsView(member: FamilyMember.previewHousehold[0])
    }
}
