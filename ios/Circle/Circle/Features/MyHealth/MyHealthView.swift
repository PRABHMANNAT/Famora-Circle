import SwiftUI

struct MyHealthView: View {
    let member: FamilyMember
    @StateObject private var healthSyncViewModel: HealthSyncViewModel

    init(member: FamilyMember) {
        self.member = member
        _healthSyncViewModel = StateObject(
            wrappedValue: HealthSyncViewModel(personID: member.id, lastSync: member.snapshot.lastSync)
        )
    }

    var body: some View {
        CircleScreenContainer {
            header
            context
            metricGrid
            MedicationAdherenceCard(medications: member.medications)
            conditions
            AppleHealthConnectionCard(
                viewModel: healthSyncViewModel,
                canConnectAppleHealth: member.canConnectAppleHealth
            )
            secondaryAccess
        }
        .navigationTitle("Health")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: AppSpacing.s) {
                Text(member.isCurrentUser ? "My Health" : "\(member.shortName)'s Health")
                    .font(AppTypography.title)
                Text(member.accessKind.title)
                    .font(AppTypography.body)
                    .foregroundStyle(AppColor.muted)
            }
            Spacer()
            Button {
                CircleHaptics.light()
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(AppColor.ink)
                    .frame(width: 46, height: 46)
                    .background(AppColor.elevated)
                    .clipShape(Circle())
            }
            .accessibilityLabel("Share")
        }
    }

    private var context: some View {
        HStack {
            SharingBadge(isShared: member.isSharingWithHousehold)
            Spacer()
            Text(member.sharingSummary)
                .font(AppTypography.caption)
                .foregroundStyle(AppColor.muted)
        }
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
                    title: "Steps",
                    value: member.snapshot.steps.formatted(),
                    status: "\(member.snapshot.exerciseMinutes) exercise min",
                    values: member.snapshot.sevenDaySteps,
                    tint: AppColor.blue
                )
            }
            MetricCard(
                icon: .recovery,
                title: "Resting HR",
                value: "\(member.snapshot.restingHeartRate)",
                status: "bpm, non-diagnostic",
                values: restingHeartValues,
                tint: AppColor.mint
            )
        }
    }

    private var conditions: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            CircleSectionHeader(title: "Conditions", actionTitle: "View all") {}
            ConditionCard(title: "No urgent flags", detail: "Circle is tracking manually entered context only.")
            ConditionCard(title: "Privacy controlled", detail: "Household and doctor sharing require explicit consent.")
        }
    }

    private var secondaryAccess: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            CircleSectionHeader(title: "More")
            HStack(spacing: AppSpacing.md) {
                quickLink("Symptoms", .symptom)
                quickLink("Records", .records)
                quickLink("Meds", .medication)
            }
        }
    }

    private func quickLink(_ title: String, _ icon: CircleIconName) -> some View {
        Button {} label: {
            VStack(spacing: AppSpacing.s) {
                CircleIconView(name: icon, selected: true, size: 24, background: AppColor.surface)
                Text(title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(AppColor.ink)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 86)
            .background(AppColor.elevated)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.lg, style: .continuous))
        }
        .buttonStyle(ScaleButtonStyle())
    }

    private var restingHeartValues: [Double] {
        let base = Double(member.snapshot.restingHeartRate)
        return [base + 2, base + 1, base, base - 1, base + 1, base, base - 2]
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

#Preview {
    NavigationStack {
        MyHealthView(member: FamilyMember.previewHousehold[0])
    }
}
