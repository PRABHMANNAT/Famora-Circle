import SwiftUI

struct SettingsView: View {
    let currentUser: FamilyMember

    var body: some View {
        List {
            Section {
                HStack(spacing: AppSpacing.md) {
                    AvatarView(member: currentUser, size: 52)
                    VStack(alignment: .leading) {
                        Text(currentUser.fullName)
                            .font(.headline)
                        Text("Dogra Household")
                            .font(.subheadline)
                            .foregroundStyle(AppColor.muted)
                        Text(currentUser.accessKind.title)
                            .font(AppTypography.caption)
                            .foregroundStyle(AppColor.muted)
                    }
                }
                .padding(.vertical, AppSpacing.xs)
            }

            Section("Account") {
                SettingsRow(title: "Personal profile", systemImage: "person.fill")
                SettingsRow(title: "Linked household", systemImage: "house.fill")
                SettingsRow(title: "Household role", systemImage: "person.badge.key.fill")
                SettingsRow(title: "Manage members", systemImage: "person.3.fill")
                SettingsRow(title: "Invitations", systemImage: "envelope.badge.fill")
                SettingsRow(title: "Sharing preferences", systemImage: "lock.shield.fill")
                SettingsRow(title: "Connected devices", systemImage: "heart.text.square.fill")
                SettingsRow(title: "Doctor access", systemImage: "stethoscope")
                SettingsRow(title: "Notifications", systemImage: "bell.fill")
            }

            Section("Privacy") {
                SettingsRow(title: "Export my data", systemImage: "square.and.arrow.up")
                SettingsRow(title: "Delete imported Apple Health data", systemImage: "trash")
                SettingsRow(title: "Leave household", systemImage: "rectangle.portrait.and.arrow.right")
                SettingsRow(title: "Delete account", systemImage: "person.crop.circle.badge.xmark")
                Text("Leaving a household does not silently delete medical data. A sole admin must appoint another admin or delete the household.")
                    .font(.footnote)
                    .foregroundStyle(AppColor.muted)
            }

            Section {
                Button(role: .destructive) {} label: {
                    Label("Sign out", systemImage: "rectangle.portrait.and.arrow.right")
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(AppColor.canvas)
        .navigationTitle("Settings")
    }
}

private struct SettingsRow: View {
    let title: String
    let systemImage: String

    var body: some View {
        Label(title, systemImage: systemImage)
    }
}

#Preview {
    NavigationStack {
        SettingsView(currentUser: FamilyMember.previewHousehold[0])
    }
}
