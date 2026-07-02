import SwiftUI

struct HealthConnectionView: View {
    @ObservedObject var viewModel: HealthSyncViewModel
    var canConnectAppleHealth = true
    @State private var isShowingRemovalConfirmation = false

    var body: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                header
                privacyCopy
                categoryList
                Toggle("Include oxygen saturation", isOn: $viewModel.includeOxygenSaturation)
                    .font(.subheadline.weight(.medium))
                troubleshooting
                actions
            }
        }
        .task {
            await viewModel.refreshAuthorizationState()
        }
        .confirmationDialog(
            "Remove imported Apple Health data from Circle?",
            isPresented: $isShowingRemovalConfirmation,
            titleVisibility: .visible
        ) {
            Button("Remove from Circle", role: .destructive) {
                Task {
                    await viewModel.removeImportedAppleHealthData()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes cloud-imported Apple Health summaries from Circle only. It never deletes data from Apple Health.")
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: AppSpacing.md) {
            Image(systemName: "heart.text.square.fill")
                .font(.title2)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.pink)
                .frame(width: 48, height: 48)
                .background(AppColor.surface)
                .clipShape(RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous))

            VStack(alignment: .leading, spacing: 5) {
                Text("Apple Health")
                    .font(AppTypography.cardTitle)
                Text(viewModel.permissionState.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(statusColor)
                Text(viewModel.lastSync.map { "Last sync \($0.formatted(.relative(presentation: .named)))" } ?? "No sync yet")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColor.muted)
            }

            Spacer()
        }
    }

    private var privacyCopy: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            Text("Circle uses your selected Apple Health data to build your private daily summary and, only with your permission, share it with your family or doctor.")
                .font(.subheadline)
                .foregroundStyle(AppColor.muted)
                .fixedSize(horizontal: false, vertical: true)
            Text("Each family member connects Apple Health privately from their own iPhone.")
                .font(AppTypography.caption)
                .foregroundStyle(AppColor.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var categoryList: some View {
        VStack(alignment: .leading, spacing: AppSpacing.sm) {
            Text("Requested categories")
                .font(.subheadline.weight(.semibold))

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: AppSpacing.sm) {
                ForEach(viewModel.requestedCategories, id: \.self) { category in
                    Label(category.displayName, systemImage: icon(for: category))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppColor.ink)
                        .lineLimit(2)
                        .minimumScaleFactor(0.85)
                }
            }
        }
    }

    private var troubleshooting: some View {
        VStack(alignment: .leading, spacing: AppSpacing.xs) {
            if case .failed(let message) = viewModel.permissionState {
                ErrorBanner(message: message)
            } else if viewModel.permissionState == .denied || viewModel.permissionState == .partiallyConnected {
                Text("To review permissions, open Settings, Privacy & Security, Health, Circle. Denied read access does not mean the data does not exist.")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColor.muted)
            } else {
                Text("Apple's permission sheet opens only after you tap Connect Apple Health.")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColor.muted)
            }
        }
    }

    private var actions: some View {
        VStack(spacing: AppSpacing.sm) {
            PrimaryButton(
                title: canConnectAppleHealth ? primaryActionTitle : "Private to this person's iPhone",
                systemImage: viewModel.permissionState == .syncing ? "clock.arrow.circlepath" : "arrow.clockwise"
            ) {
                Task {
                    await viewModel.connectAndSync()
                }
            }
            .disabled(!canConnectAppleHealth || viewModel.permissionState == .syncing || viewModel.permissionState == .unavailable)

            Button(role: .destructive) {
                isShowingRemovalConfirmation = true
            } label: {
                Label("Remove imported Apple Health data from Circle", systemImage: "trash")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderless)
        }
    }

    private var primaryActionTitle: String {
        switch viewModel.permissionState {
        case .connected, .partiallyConnected:
            "Sync now"
        case .syncing:
            "Syncing"
        default:
            "Connect Apple Health"
        }
    }

    private var statusColor: Color {
        switch viewModel.permissionState {
        case .connected:
            .green
        case .partiallyConnected:
            .orange
        case .failed, .denied:
            .red
        default:
            AppColor.muted
        }
    }

    private func icon(for category: HealthMetricKind) -> String {
        switch category {
        case .steps: "figure.walk"
        case .activeEnergy: "flame.fill"
        case .exerciseMinutes: "figure.run"
        case .sleep: "bed.double.fill"
        case .heartRate, .restingHeartRate: "heart.fill"
        case .heartRateVariability: "waveform.path.ecg"
        case .weight: "scalemass.fill"
        case .workouts: "dumbbell.fill"
        case .oxygenSaturation: "lungs.fill"
        }
    }
}

#Preview {
    HealthConnectionView(
        viewModel: HealthSyncViewModel(
            personID: FamilyMember.previewHousehold[0].id,
            lastSync: FamilyMember.previewHousehold[0].snapshot.lastSync
        )
    )
    .padding()
    .background(AppColor.canvas)
}
