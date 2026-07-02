import SwiftUI

struct PersonDetailView: View {
    let member: FamilyMember

    var body: some View {
        CircleScreenContainer {
            profile
            metricGrid
            sevenDayDirection
            latestContext
        }
        .navigationTitle(member.shortName)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var profile: some View {
        VStack(alignment: .leading, spacing: AppSpacing.lg) {
            HStack(spacing: AppSpacing.md) {
                AvatarView(member: member, size: 78)
                VStack(alignment: .leading, spacing: 4) {
                    Text(member.fullName)
                        .font(AppTypography.screenTitle)
                        .foregroundStyle(AppColor.ink)
                    Text(member.relationship.rawValue)
                        .font(AppTypography.body)
                        .foregroundStyle(AppColor.muted)
                    Text(member.accessKind.title)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColor.muted)
                }
                Spacer()
            }
            HStack(spacing: AppSpacing.sm) {
                SharingBadge(isShared: member.isSharingWithHousehold)
                Text(member.sharingSummary)
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, AppSpacing.sm)
                    .padding(.vertical, AppSpacing.s)
                    .background(AppColor.surface)
                    .clipShape(Capsule())
                if member.hasDoctorAccess {
                    Label("Doctor access", systemImage: "eye.fill")
                        .font(.caption.weight(.bold))
                        .padding(.horizontal, AppSpacing.sm)
                        .padding(.vertical, AppSpacing.s)
                        .background(AppColor.green)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(AppSpacing.lg)
        .background(AppColor.elevated)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.xl, style: .continuous))
    }

    private var metricGrid: some View {
        VStack(spacing: AppSpacing.md) {
            HStack(spacing: AppSpacing.md) {
                MetricCard(
                    icon: .sleep,
                    title: "Sleep",
                    value: AppFormatters.durationFromMinutes(member.snapshot.sleepMinutes),
                    status: direction(values: member.snapshot.sevenDaySleep),
                    values: member.snapshot.sevenDaySleep,
                    tint: AppColor.lavender
                )
                MetricCard(
                    icon: .activity,
                    title: "Activity",
                    value: "\(member.snapshot.activityScore)",
                    status: "\(member.snapshot.steps.formatted()) steps",
                    values: member.snapshot.sevenDaySteps,
                    tint: AppColor.blue
                )
            }
            MetricCard(
                icon: .recovery,
                title: "Recovery",
                value: "\(member.snapshot.recoveryScore)",
                status: "Informational only",
                values: recoveryValues,
                tint: AppColor.mint
            )
        }
    }

    private var sevenDayDirection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            CircleSectionHeader(title: "Seven-day direction")
            HStack(spacing: AppSpacing.md) {
                CircleIconView(name: .activity, selected: true, size: 24, background: AppColor.blue)
                VStack(alignment: .leading, spacing: 4) {
                    Text(direction(values: member.snapshot.sevenDaySteps))
                        .font(.headline)
                    Text("Based on shared daily summaries. No clinical conclusion is inferred.")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColor.muted)
                }
                Spacer()
            }
            .padding(AppSpacing.lg)
            .background(AppColor.elevated)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.xl, style: .continuous))
        }
    }

    private var latestContext: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            CircleSectionHeader(title: "Latest context")
            VStack(spacing: AppSpacing.sm) {
                contextRow(
                    icon: .medication,
                    title: member.medications.first?.name ?? "No medication event",
                    detail: member.medications.first?.adherenceText ?? "Nothing shared today",
                    tint: AppColor.peach
                )
                contextRow(
                    icon: .symptom,
                    title: member.symptoms.first?.title ?? "No symptom logged",
                    detail: member.symptoms.first.map { "Severity \($0.severity) • \(AppFormatters.relative($0.occurredAt))" } ?? "Manual logs will appear here",
                    tint: AppColor.lavender
                )
            }
            .padding(AppSpacing.md)
            .background(AppColor.elevated)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.xl, style: .continuous))
        }
    }

    private func contextRow(icon: CircleIconName, title: String, detail: String, tint: Color) -> some View {
        HStack(spacing: AppSpacing.md) {
            CircleIconView(name: icon, selected: true, size: 24, background: tint)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColor.muted)
            }
            Spacer()
        }
        .padding(.vertical, AppSpacing.s)
    }

    private var recoveryValues: [Double] {
        let base = Double(member.snapshot.recoveryScore)
        return [base - 2, base, base + 1, base - 1, base + 2, base, base + 1]
    }

    private func direction(values: [Double]) -> String {
        guard let first = values.first, let last = values.last else {
            return "No recent data"
        }
        if last > first + 8 { return "Improving" }
        if last < first - 8 { return "Below recent baseline" }
        return "Stable"
    }
}

struct SectionBlock<Content: View>: View {
    let title: String
    let content: Content

    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            Text(title)
                .font(AppTypography.sectionTitle)
            SurfaceCard {
                content
            }
        }
    }
}

struct RowItem: View {
    let title: String
    let detail: String
    let systemImage: String

    var body: some View {
        HStack(spacing: AppSpacing.md) {
            Image(systemName: systemImage)
                .frame(width: 32, height: 32)
                .background(AppColor.surface)
                .clipShape(Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(AppColor.muted)
            }
            Spacer()
        }
    }
}

#Preview {
    NavigationStack {
        PersonDetailView(member: FamilyMember.previewHousehold[1])
    }
}
