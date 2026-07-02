import SwiftUI

enum AppSpacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 6
    static let s: CGFloat = 8
    static let sm: CGFloat = 10
    static let m: CGFloat = 12
    static let md: CGFloat = 16
    static let ml: CGFloat = 20
    static let lg: CGFloat = 24
    static let xl: CGFloat = 32
    static let xxl: CGFloat = 40
}

enum AppRadius {
    static let sm: CGFloat = 18
    static let md: CGFloat = 22
    static let lg: CGFloat = 26
    static let xl: CGFloat = 30
}

enum AppColor {
    static let canvas = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.06, green: 0.06, blue: 0.07, alpha: 1)
            : UIColor(red: 0.975, green: 0.965, blue: 0.94, alpha: 1)
    })
    static let surface = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.12, green: 0.12, blue: 0.13, alpha: 1)
            : UIColor(red: 0.94, green: 0.935, blue: 0.92, alpha: 1)
    })
    static let elevated = Color(uiColor: .systemBackground)
    static let ink = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.94, green: 0.94, blue: 0.92, alpha: 1)
            : UIColor(red: 0.08, green: 0.08, blue: 0.09, alpha: 1)
    })
    static let muted = Color(uiColor: .secondaryLabel)
    static let lavender = Color(red: 0.88, green: 0.85, blue: 0.98)
    static let blue = Color(red: 0.78, green: 0.90, blue: 0.98)
    static let peach = Color(red: 0.98, green: 0.84, blue: 0.75)
    static let green = Color(red: 0.82, green: 0.94, blue: 0.82)
    static let mint = Color(red: 0.76, green: 0.92, blue: 0.86)
}

enum AppTypography {
    static let eyebrow = Font.footnote.weight(.semibold)
    static let title = Font.system(size: 36, weight: .bold, design: .default)
    static let screenTitle = Font.system(size: 31, weight: .bold, design: .default)
    static let sectionTitle = Font.system(size: 19, weight: .semibold, design: .default)
    static let cardTitle = Font.headline.weight(.semibold)
    static let metric = Font.system(size: 32, weight: .bold, design: .rounded)
    static let body = Font.body
    static let caption = Font.system(size: 12, weight: .medium, design: .default)
}

struct SurfaceCard<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(AppSpacing.md)
            .background(AppColor.elevated)
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.lg, style: .continuous))
            .shadow(color: .black.opacity(0.06), radius: 18, x: 0, y: 10)
    }
}

struct MetricPill: View {
    let title: String
    let value: String
    let systemImage: String
    let tint: Color

    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: systemImage)
                .font(.subheadline.weight(.semibold))
                .frame(width: 28, height: 28)
                .background(tint)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(AppTypography.caption)
                    .foregroundStyle(AppColor.muted)
                Text(value)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppColor.ink)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, AppSpacing.sm)
        .padding(.vertical, AppSpacing.sm)
        .background(AppColor.surface)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous))
    }
}

struct AvatarRail: View {
    let members: [FamilyMember]
    @Binding var selectedMember: FamilyMember

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: AppSpacing.md) {
                ForEach(members) { member in
                    Button {
                        selectedMember = member
                    } label: {
                        VStack(spacing: AppSpacing.xs) {
                            AvatarView(member: member, size: 62)
                                .overlay {
                                    Circle()
                                        .stroke(selectedMember.id == member.id ? AppColor.ink : .clear, lineWidth: 2)
                                }
                            Text(member.shortName)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(AppColor.ink)
                                .lineLimit(1)
                        }
                        .frame(width: 76)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Select \(member.fullName)")
                }
            }
            .padding(.horizontal, AppSpacing.lg)
            .padding(.vertical, AppSpacing.xs)
        }
    }
}

struct AvatarView: View {
    let member: FamilyMember
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(member.accent)
            Text(member.initials)
                .font(.system(size: size * 0.34, weight: .semibold, design: .rounded))
                .foregroundStyle(AppColor.ink)
        }
        .frame(width: size, height: size)
    }
}

struct ScoreCard: View {
    let title: String
    let score: Int
    let caption: String
    let tint: Color
    let systemImage: String

    var body: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: AppSpacing.md) {
                HStack {
                    Image(systemName: systemImage)
                        .font(.headline)
                        .frame(width: 34, height: 34)
                        .background(tint)
                        .clipShape(Circle())
                    Spacer()
                    Text("\(score)")
                        .font(.system(.title2, design: .serif).weight(.bold))
                        .foregroundStyle(AppColor.ink)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(AppTypography.cardTitle)
                    Text(caption)
                        .font(AppTypography.caption)
                        .foregroundStyle(AppColor.muted)
                        .lineLimit(2)
                }
            }
        }
    }
}

struct TrendSparkline: View {
    let values: [Double]
    let tint: Color

    var body: some View {
        GeometryReader { proxy in
            let maxValue = values.max() ?? 1
            let minValue = values.min() ?? 0
            let spread = max(maxValue - minValue, 1)
            let step = values.count > 1 ? proxy.size.width / CGFloat(values.count - 1) : 0

            Path { path in
                for index in values.indices {
                    let x = CGFloat(index) * step
                    let normalized = (values[index] - minValue) / spread
                    let y = proxy.size.height - CGFloat(normalized) * proxy.size.height
                    if index == values.startIndex {
                        path.move(to: CGPoint(x: x, y: y))
                    } else {
                        path.addLine(to: CGPoint(x: x, y: y))
                    }
                }
            }
            .stroke(tint, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
        }
        .frame(height: 48)
    }
}

struct EmptyState: View {
    let title: String
    let message: String
    let systemImage: String

    var body: some View {
        VStack(spacing: AppSpacing.md) {
            Image(systemName: systemImage)
                .font(.title2)
                .frame(width: 48, height: 48)
                .background(AppColor.blue)
                .clipShape(Circle())
            Text(title)
                .font(AppTypography.cardTitle)
            Text(message)
                .font(AppTypography.body)
                .foregroundStyle(AppColor.muted)
                .multilineTextAlignment(.center)
        }
        .padding(AppSpacing.lg)
    }
}

struct LoadingState: View {
    var body: some View {
        VStack(spacing: AppSpacing.md) {
            ProgressView()
                .controlSize(.large)
            Text("Loading household snapshot")
                .font(AppTypography.body)
                .foregroundStyle(AppColor.muted)
        }
        .frame(maxWidth: .infinity, minHeight: 220)
    }
}

struct ErrorBanner: View {
    let message: String

    var body: some View {
        HStack(spacing: AppSpacing.sm) {
            Image(systemName: "exclamationmark.triangle.fill")
            Text(message)
                .font(.subheadline)
            Spacer()
        }
        .foregroundStyle(AppColor.ink)
        .padding(AppSpacing.md)
        .background(AppColor.peach)
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.sm, style: .continuous))
    }
}

struct PrimaryButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.headline)
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.md)
        .background(AppColor.ink)
        .foregroundStyle(.white)
        .clipShape(Capsule())
        }
    }
}

struct SecondaryButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.headline)
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.md)
        .background(AppColor.surface)
        .foregroundStyle(AppColor.ink)
        .clipShape(Capsule())
        }
    }
}

struct PrivacyBadge: View {
    let isShared: Bool

    var body: some View {
        Label(isShared ? "Shared with household" : "Private to you", systemImage: isShared ? "person.2.fill" : "lock.fill")
            .font(.caption.weight(.semibold))
            .padding(.horizontal, AppSpacing.sm)
            .padding(.vertical, AppSpacing.xs)
            .background(isShared ? AppColor.green : AppColor.lavender)
            .clipShape(Capsule())
            .foregroundStyle(AppColor.ink)
    }
}
