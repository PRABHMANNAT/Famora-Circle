import SwiftUI

struct JourneyView: View {
    let member: FamilyMember
    @State private var mode = "Week"
    private let modes = ["Day", "Week"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.lg) {
                Picker("Mode", selection: $mode) {
                    ForEach(modes, id: \.self) { mode in
                        Text(mode)
                    }
                }
                .pickerStyle(.segmented)

                SectionBlock(title: "\(member.shortName)'s journey") {
                    VStack(spacing: AppSpacing.md) {
                        TrendSparkline(values: member.snapshot.sevenDaySteps, tint: AppColor.ink)
                        MetricPill(title: "Steps", value: member.snapshot.steps.formatted(), systemImage: "figure.walk", tint: AppColor.green)
                        MetricPill(title: "Sleep", value: AppFormatters.durationFromMinutes(member.snapshot.sleepMinutes), systemImage: "bed.double.fill", tint: AppColor.lavender)
                        MetricPill(title: "Exercise", value: "\(member.snapshot.exerciseMinutes) min", systemImage: "figure.run", tint: AppColor.peach)
                        MetricPill(title: "Heart rate", value: "\(member.snapshot.restingHeartRate) bpm resting", systemImage: "heart.fill", tint: AppColor.blue)
                        MetricPill(title: "HRV", value: "\(member.snapshot.hrv) ms", systemImage: "waveform.path.ecg", tint: AppColor.mint)
                    }
                }

                Text("Trends are informational and should not be read as a diagnosis.")
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColor.muted)
            }
            .padding(AppSpacing.lg)
        }
        .background(AppColor.canvas)
        .navigationTitle("Journey")
    }
}

#Preview {
    NavigationStack {
        JourneyView(member: FamilyMember.previewHousehold[0])
    }
}
