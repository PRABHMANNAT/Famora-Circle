import SwiftUI

struct CircleChatMessage: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let isUser: Bool
}

struct CircleChatView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var composerText = ""
    @State private var messages: [CircleChatMessage] = [
        CircleChatMessage(text: "Tell me how you're feeling. I can help log symptoms, timing and supporting notes. This app is not for emergency care.", isUser: false)
    ]

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                LazyVStack(spacing: AppSpacing.md) {
                    ForEach(messages) { message in
                        CircleChatBubble(text: message.text, isUser: message.isUser)
                    }
                }
                .padding(AppSpacing.lg)
            }
            .background(AppColor.canvas)

            CircleChatComposer(text: $composerText, onSend: send)
                .padding(.horizontal, AppSpacing.lg)
                .padding(.top, AppSpacing.sm)
                .padding(.bottom, AppSpacing.md)
                .background(AppColor.canvas)
        }
        .background(AppColor.canvas.ignoresSafeArea())
    }

    private var header: some View {
        HStack(spacing: AppSpacing.md) {
            CircleIconView(name: .circleAI, selected: true, size: 28, background: AppColor.lavender)
            VStack(alignment: .leading, spacing: 2) {
                Text("Circle AI")
                    .font(AppTypography.screenTitle)
                Text("Health logging assistant")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColor.muted)
            }
            Spacer()
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(AppColor.ink)
                    .frame(width: 44, height: 44)
                    .background(AppColor.elevated)
                    .clipShape(Circle())
            }
            .accessibilityLabel("Close")
        }
        .padding(.horizontal, AppSpacing.lg)
        .padding(.top, AppSpacing.lg)
        .padding(.bottom, AppSpacing.md)
        .background(AppColor.canvas)
    }

    private func send() {
        let text = composerText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        messages.append(CircleChatMessage(text: text, isUser: true))
        composerText = ""

        withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
            messages.append(
                CircleChatMessage(
                    text: "Here's what I'm hearing: you described a symptom or change worth tracking. Would you like me to log this with severity and timing? Consider checking in with your clinician if it continues.",
                    isUser: false
                )
            )
        }
    }
}

#Preview {
    CircleChatView()
}
