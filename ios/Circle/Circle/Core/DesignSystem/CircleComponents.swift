import SwiftUI
import UIKit

enum CircleHaptics {
    @MainActor
    static func light() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    @MainActor
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

struct CircleScreenContainer<Content: View>: View {
    let bottomPadding: CGFloat
    let content: Content

    init(bottomPadding: CGFloat = 112, @ViewBuilder content: () -> Content) {
        self.bottomPadding = bottomPadding
        self.content = content()
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: AppSpacing.lg) {
                content
            }
            .padding(.horizontal, AppSpacing.lg)
            .padding(.top, AppSpacing.lg)
            .padding(.bottom, bottomPadding)
        }
        .scrollIndicators(.hidden)
        .background(AppColor.canvas.ignoresSafeArea())
    }
}

struct CircleNavigationBar: View {
    let selectedTab: AppTab
    let onSelect: (AppTab) -> Void
    let onAdd: () -> Void

    var body: some View {
        HStack(spacing: AppSpacing.md) {
            navItem(.home, icon: .home, label: "Home")
            navItem(.health, icon: .health, label: "Health")

            Button {
                CircleHaptics.light()
                onAdd()
            } label: {
                CircleIconView(name: .add, selected: true, size: 28, color: .white)
                    .frame(width: 60, height: 60)
                    .background(AppColor.ink)
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.18), radius: 16, x: 0, y: 8)
            }
            .buttonStyle(ScaleButtonStyle())
            .accessibilityLabel("Add")

            navItem(.profile, icon: .profile, label: "Profile")
        }
        .padding(.horizontal, AppSpacing.md)
        .padding(.vertical, AppSpacing.sm)
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
        .shadow(color: .black.opacity(0.10), radius: 24, x: 0, y: 12)
        .padding(.horizontal, AppSpacing.lg)
        .padding(.bottom, AppSpacing.sm)
    }

    private func navItem(_ tab: AppTab, icon: CircleIconName, label: String) -> some View {
        Button {
            CircleHaptics.light()
            withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                onSelect(tab)
            }
        } label: {
            VStack(spacing: 2) {
                CircleIconView(name: icon, selected: selectedTab == tab, size: 24)
                Text(label)
                    .font(.caption2.weight(selectedTab == tab ? .bold : .semibold))
                    .foregroundStyle(selectedTab == tab ? AppColor.ink : AppColor.muted)
            }
            .frame(minWidth: 56, minHeight: 56)
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityLabel(label)
    }
}

struct CirclePrimaryActionButton: View {
    let title: String
    let icon: CircleIconName
    let action: () -> Void

    var body: some View {
        Button {
            CircleHaptics.light()
            action()
        } label: {
            HStack(spacing: AppSpacing.sm) {
                CircleIconView(name: icon, selected: true, size: 22, color: .white)
                Text(title)
                    .font(.headline)
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .foregroundStyle(.white)
            .background(AppColor.ink)
            .clipShape(Capsule())
        }
        .buttonStyle(ScaleButtonStyle())
    }
}

struct FamilyAvatarRail: View {
    let members: [FamilyMember]
    @Binding var selectedMember: FamilyMember

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: AppSpacing.md) {
                ForEach(members) { member in
                    Button {
                        CircleHaptics.light()
                        withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
                            selectedMember = member
                        }
                    } label: {
                        VStack(spacing: AppSpacing.xs) {
                            AvatarView(member: member, size: selectedMember.id == member.id ? 68 : 58)
                                .overlay {
                                    Circle()
                                        .stroke(selectedMember.id == member.id ? AppColor.ink : Color.clear, lineWidth: 3)
                                }
                            Text(member.shortName)
                                .font(.caption.weight(selectedMember.id == member.id ? .bold : .semibold))
                                .foregroundStyle(selectedMember.id == member.id ? AppColor.ink : AppColor.muted)
                        }
                        .frame(width: 78, height: 98)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Show \(member.fullName)")
                }
            }
            .padding(.horizontal, AppSpacing.lg)
        }
        .padding(.horizontal, -AppSpacing.lg)
    }
}

struct MetricCard: View {
    let icon: CircleIconName
    let title: String
    let value: String
    let status: String
    let values: [Double]
    let tint: Color

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: AppRadius.lg, style: .continuous)
                .fill(tint.opacity(0.72))
                .overlay(
                    LinearGradient(colors: [.white.opacity(0.42), .clear], startPoint: .topLeading, endPoint: .bottomTrailing)
                        .clipShape(RoundedRectangle(cornerRadius: AppRadius.lg, style: .continuous))
                )

            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack {
                    CircleIconView(name: icon, selected: true, size: 24, background: .white.opacity(0.52))
                    Spacer()
                    MiniBars(values: values, tint: AppColor.ink.opacity(0.55))
                        .frame(width: 48, height: 24)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppColor.ink.opacity(0.70))
                    Text(value)
                        .font(AppTypography.metric)
                        .foregroundStyle(AppColor.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                    Text(status)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColor.ink.opacity(0.62))
                        .lineLimit(2)
                }
            }
            .padding(AppSpacing.md)
        }
        .frame(maxWidth: .infinity, minHeight: 164, alignment: .leading)
        .overlay {
            RoundedRectangle(cornerRadius: AppRadius.lg, style: .continuous)
                .stroke(.white.opacity(0.55), lineWidth: 1)
        }
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.lg, style: .continuous))
        .shadow(color: .black.opacity(0.10), radius: 22, x: 0, y: 12)
        .accessibilityElement(children: .combine)
    }
}

struct HouseholdSummaryCard: View {
    let summary: String
    let member: FamilyMember

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            HStack {
                CircleIconView(name: .familySummary, selected: true, size: 24, background: AppColor.mint)
                Text("Family summary")
                    .font(AppTypography.sectionTitle)
                Spacer()
            }
            Text(summary)
                .font(AppTypography.body)
                .foregroundStyle(AppColor.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text("Currently focused on \(member.shortName)")
                .font(AppTypography.caption)
                .foregroundStyle(AppColor.muted)
        }
        .padding(AppSpacing.lg)
        .background(AppColor.elevated)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.xl, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 18, x: 0, y: 10)
    }
}

struct RecentUpdateRow: View {
    let update: UpdateItem

    var body: some View {
        HStack(spacing: AppSpacing.md) {
            CircleIconView(name: iconName, selected: true, size: 22, background: update.tint)
            VStack(alignment: .leading, spacing: 3) {
                Text(update.title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppColor.ink)
                Text(update.detail)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColor.muted)
                    .lineLimit(2)
            }
            Spacer()
        }
        .padding(.vertical, AppSpacing.sm)
    }

    private var iconName: CircleIconName {
        if update.title.localizedCaseInsensitiveContains("medication") { return .medication }
        if update.title.localizedCaseInsensitiveContains("doctor") { return .profile }
        if update.title.localizedCaseInsensitiveContains("health") { return .appleHealth }
        return .familySummary
    }
}

struct MedicationAdherenceCard: View {
    let medications: [MedicationSummary]

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            CircleSectionHeader(title: "Medications", actionTitle: "View all") {}
            HStack(spacing: AppSpacing.md) {
                CircleIconView(name: .medication, selected: true, size: 24, background: AppColor.peach)
                VStack(alignment: .leading, spacing: 4) {
                    Text(medications.first?.name ?? "No active medications")
                        .font(.headline)
                    Text(medications.first?.adherenceText ?? "Nothing scheduled today")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColor.muted)
                }
                Spacer()
            }
        }
        .padding(AppSpacing.lg)
        .background(AppColor.elevated)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.xl, style: .continuous))
    }
}

struct ConditionCard: View {
    let title: String
    let detail: String

    var body: some View {
        HStack(spacing: AppSpacing.md) {
            CircleIconView(name: .recovery, selected: true, size: 22, background: AppColor.mint)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                Text(detail)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColor.muted)
            }
            Spacer()
        }
        .padding(AppSpacing.md)
        .background(AppColor.elevated)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous))
    }
}

struct AppleHealthConnectionCard: View {
    @ObservedObject var viewModel: HealthSyncViewModel
    var canConnectAppleHealth = true

    var body: some View {
        HStack(spacing: AppSpacing.md) {
            CircleIconView(name: .appleHealth, selected: true, size: 24, color: .pink, background: AppColor.surface)
            VStack(alignment: .leading, spacing: 3) {
                Text("Apple Health")
                    .font(.headline)
                Text(detailText)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColor.muted)
            }
            Spacer()
            Button("Sync") {
                Task {
                    try? await viewModel.syncNow()
                    CircleHaptics.success()
                }
            }
            .font(.subheadline.weight(.bold))
            .buttonStyle(.borderedProminent)
            .tint(AppColor.ink)
            .disabled(!canConnectAppleHealth || viewModel.permissionState == .syncing || viewModel.permissionState == .unavailable)
        }
        .padding(AppSpacing.lg)
        .background(AppColor.elevated)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.xl, style: .continuous))
        .task {
            await viewModel.refreshAuthorizationState()
        }
    }

    private var detailText: String {
        if !canConnectAppleHealth {
            return "Each family member connects Apple Health privately from their own iPhone."
        }
        return viewModel.lastSync.map { "Last sync \($0.formatted(.relative(presentation: .named)))" } ?? viewModel.permissionState.title
    }
}

struct CircleSectionHeader: View {
    let title: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        HStack {
            Text(title)
                .font(AppTypography.sectionTitle)
                .foregroundStyle(AppColor.ink)
            Spacer()
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppColor.muted)
            }
        }
    }
}

struct CircleEmptyState: View {
    let title: String
    let message: String
    let icon: CircleIconName

    var body: some View {
        VStack(spacing: AppSpacing.md) {
            CircleIconView(name: icon, selected: true, size: 28, background: AppColor.blue)
            Text(title)
                .font(.headline)
            Text(message)
                .font(AppTypography.body)
                .foregroundStyle(AppColor.muted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(AppSpacing.xl)
        .background(AppColor.elevated)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.xl, style: .continuous))
    }
}

struct CircleLoadingState: View {
    var body: some View {
        VStack(spacing: AppSpacing.md) {
            RoundedRectangle(cornerRadius: AppRadius.xl, style: .continuous)
                .fill(AppColor.surface)
                .frame(height: 168)
                .redacted(reason: .placeholder)
            RoundedRectangle(cornerRadius: AppRadius.lg, style: .continuous)
                .fill(AppColor.surface)
                .frame(height: 92)
                .redacted(reason: .placeholder)
        }
    }
}

struct CircleErrorBanner: View {
    let message: String

    var body: some View {
        ErrorBanner(message: message)
    }
}

struct SharingBadge: View {
    let isShared: Bool

    var body: some View {
        PrivacyBadge(isShared: isShared)
    }
}

struct CircleActionSheet: View {
    let onTalkToCircle: () -> Void

    private let actions: [(CircleIconName, String, String)] = [
        (.circleAI, "Talk to Circle", "Describe how you feel"),
        (.symptom, "Log a symptom", "Severity and timing"),
        (.medication, "Log medication", "Taken, skipped or missed"),
        (.records, "Upload a record", "PDF, image or file"),
        (.familySummary, "Add family member", "Invite or manage manually")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.lg) {
            Capsule()
                .fill(AppColor.muted.opacity(0.25))
                .frame(width: 42, height: 5)
                .frame(maxWidth: .infinity)
            Text("Add to Circle")
                .font(AppTypography.screenTitle)
            VStack(spacing: AppSpacing.sm) {
                ForEach(actions, id: \.1) { item in
                    Button {
                        CircleHaptics.light()
                        if item.0 == .circleAI {
                            onTalkToCircle()
                        }
                    } label: {
                        HStack(spacing: AppSpacing.md) {
                            CircleIconView(name: item.0, selected: true, size: 24, background: item.0 == .circleAI ? AppColor.lavender : AppColor.surface)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.1)
                                    .font(.headline)
                                    .foregroundStyle(AppColor.ink)
                                Text(item.2)
                                    .font(AppTypography.caption)
                                    .foregroundStyle(AppColor.muted)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(AppColor.muted)
                        }
                        .padding(AppSpacing.md)
                        .background(AppColor.elevated)
                        .clipShape(RoundedRectangle(cornerRadius: AppRadius.md, style: .continuous))
                    }
                    .buttonStyle(ScaleButtonStyle())
                }
            }
        }
        .padding(AppSpacing.lg)
        .background(AppColor.canvas)
    }
}

struct CircleChatBubble: View {
    let text: String
    let isUser: Bool

    var body: some View {
        Text(text)
            .font(AppTypography.body)
            .foregroundStyle(isUser ? .white : AppColor.ink)
            .padding(.horizontal, AppSpacing.md)
            .padding(.vertical, AppSpacing.sm)
            .background(isUser ? AppColor.ink : AppColor.elevated)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .frame(maxWidth: .infinity, alignment: isUser ? .trailing : .leading)
            .padding(isUser ? .leading : .trailing, 54)
    }
}

struct CircleChatComposer: View {
    @Binding var text: String
    var placeholder = "Tell me how you're feeling..."
    let onSend: () -> Void

    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            Button {} label: {
                Image(systemName: "paperclip")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.78))
                    .frame(width: 36, height: 36)
            }
            .accessibilityLabel("Attach")

            TextField(placeholder, text: $text, axis: .vertical)
                .font(.body.weight(.medium))
                .foregroundStyle(.white)
                .tint(.white)
                .lineLimit(1...3)

            Button {
                guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
                CircleHaptics.light()
                onSend()
            } label: {
                UpArrowIcon()
                    .stroke(AppColor.ink, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                    .frame(width: 24, height: 24)
                    .frame(width: 48, height: 48)
                    .background(.white)
                    .clipShape(Circle())
                    .opacity(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1)
            }
            .buttonStyle(ScaleButtonStyle())
            .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .accessibilityLabel("Send")
        }
        .padding(.leading, AppSpacing.md)
        .padding(.trailing, AppSpacing.xs)
        .frame(minHeight: 64)
        .background(AppColor.ink)
        .overlay {
            Capsule()
                .stroke(.white.opacity(0.12), lineWidth: 1)
                .padding(1)
        }
        .clipShape(Capsule())
    }
}

struct UpArrowIcon: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let midX = rect.midX
        path.move(to: CGPoint(x: midX, y: rect.maxY * 0.78))
        path.addLine(to: CGPoint(x: midX, y: rect.minY + rect.height * 0.20))
        path.move(to: CGPoint(x: rect.minX + rect.width * 0.26, y: rect.minY + rect.height * 0.42))
        path.addLine(to: CGPoint(x: midX, y: rect.minY + rect.height * 0.18))
        path.addLine(to: CGPoint(x: rect.maxX - rect.width * 0.26, y: rect.minY + rect.height * 0.42))
        return path
    }
}

private struct MiniBars: View {
    let values: [Double]
    let tint: Color

    var body: some View {
        let maxValue = max(values.max() ?? 1, 1)
        HStack(alignment: .bottom, spacing: 3) {
            ForEach(Array(values.suffix(7).enumerated()), id: \.offset) { _, value in
                Capsule()
                    .fill(tint)
                    .frame(width: 4, height: max(6, CGFloat(value / maxValue) * 24))
            }
        }
    }
}

struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: configuration.isPressed)
    }
}

#Preview("Components") {
    CircleScreenContainer {
        MetricCard(icon: .sleep, title: "Sleep", value: "7h 18m", status: "Stable", values: [4, 6, 5, 7], tint: AppColor.lavender)
        HouseholdSummaryCard(summary: "The household looks steady today.", member: FamilyMember.previewHousehold[0])
        MedicationAdherenceCard(medications: FamilyMember.previewHousehold[0].medications)
        CircleChatComposer(text: .constant(""), onSend: {})
    }
}
