import SwiftUI

struct HomeView: View {
    @ObservedObject var viewModel: HomeViewModel

    var body: some View {
        CircleScreenContainer {
            if viewModel.isLoading {
                CircleLoadingState()
            } else {
                header
                FamilyAvatarRail(members: viewModel.members, selectedMember: $viewModel.selectedMember)
                metricGrid
                selectedMemberButton
                HouseholdSummaryCard(summary: viewModel.householdSummary, member: viewModel.selectedMember)
                recentUpdates
            }
        }
        .navigationDestination(for: FamilyMember.self) { member in
            PersonDetailView(member: member)
        }
        .refreshable {
            await viewModel.refresh()
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: AppSpacing.s) {
                Text("Circle by Swasth")
                    .font(AppTypography.eyebrow)
                    .textCase(.uppercase)
                    .foregroundStyle(AppColor.muted)
                Text("How is your family doing today?")
                    .font(AppTypography.screenTitle)
                    .foregroundStyle(AppColor.ink)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            Button {} label: {
                Image(systemName: "bell")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(AppColor.ink)
                    .frame(width: 46, height: 46)
                    .background(AppColor.elevated)
                    .clipShape(Circle())
            }
            .buttonStyle(ScaleButtonStyle())
            .accessibilityLabel("Notifications")
        }
    }

    private var selectedMemberButton: some View {
        NavigationLink(value: viewModel.selectedMember) {
            HStack(spacing: AppSpacing.md) {
                AvatarView(member: viewModel.selectedMember, size: 48)
                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.selectedMember.fullName)
                        .font(.headline)
                        .foregroundStyle(AppColor.ink)
                    Text("Viewing \(viewModel.selectedMember.relationship.rawValue.lowercased()) summary")
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColor.muted)
                }
                Spacer()
                SharingBadge(isShared: viewModel.selectedMember.isSharingWithHousehold)
            }
            .padding(AppSpacing.md)
            .background(AppColor.elevated)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.lg, style: .continuous))
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityLabel("Open \(viewModel.selectedMember.fullName)'s details")
        .id(viewModel.selectedMember.id)
        .transition(.opacity.combined(with: .scale(scale: 0.98)))
    }

    private var metricGrid: some View {
        VStack(spacing: AppSpacing.md) {
            HStack(spacing: AppSpacing.md) {
                MetricCard(
                    icon: .sleep,
                    title: "Sleep",
                    value: AppFormatters.durationFromMinutes(viewModel.selectedMember.snapshot.sleepMinutes),
                    status: direction(values: viewModel.selectedMember.snapshot.sevenDaySleep),
                    values: viewModel.selectedMember.snapshot.sevenDaySleep,
                    tint: AppColor.lavender
                )

                MetricCard(
                    icon: .activity,
                    title: "Activity",
                    value: "\(viewModel.selectedMember.snapshot.activityScore)",
                    status: "\(viewModel.selectedMember.snapshot.steps.formatted()) steps",
                    values: viewModel.selectedMember.snapshot.sevenDaySteps,
                    tint: AppColor.blue
                )
            }
            MetricCard(
                icon: .recovery,
                title: "Recovery",
                value: "\(viewModel.selectedMember.snapshot.recoveryScore)",
                status: "Informational only",
                values: recoveryValues,
                tint: AppColor.mint
            )
        }
        .id(viewModel.selectedMember.id)
        .transition(.opacity)
        .animation(.spring(response: 0.34, dampingFraction: 0.86), value: viewModel.selectedMember.id)
    }

    private var recentUpdates: some View {
        VStack(alignment: .leading, spacing: AppSpacing.md) {
            CircleSectionHeader(title: "Recent updates")
            if viewModel.recentUpdates.isEmpty {
                CircleEmptyState(title: "No updates yet", message: "New syncs, notes and records will appear here.", icon: .familySummary)
            } else {
                VStack(spacing: AppSpacing.xs) {
                    ForEach(Array(viewModel.recentUpdates.prefix(3))) { update in
                        RecentUpdateRow(update: update)
                    }
                }
                .padding(AppSpacing.md)
                .background(AppColor.elevated)
                .clipShape(RoundedRectangle(cornerRadius: AppRadius.xl, style: .continuous))
            }
        }
    }

    private var recoveryValues: [Double] {
        let base = Double(viewModel.selectedMember.snapshot.recoveryScore)
        return [base - 4, base - 1, base + 2, base - 3, base + 1, base, base + 2].map { max(0, min(100, $0)) }
    }

    private func direction(values: [Double]) -> String {
        guard let first = values.first, let last = values.last else {
            return "No recent data"
        }
        let delta = last - first
        if delta > 8 { return "Improving" }
        if delta < -8 { return "Below recent baseline" }
        return "Stable"
    }
}

#Preview {
    NavigationStack {
        HomeView(viewModel: HomeViewModel())
    }
}
