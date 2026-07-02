import Foundation
import SwiftUI

enum Relationship: String, CaseIterable, Codable, Hashable {
    case selfProfile = "Self"
    case partner = "Partner"
    case child = "Child"
    case parent = "Parent"
    case sibling = "Sibling"
    case grandparent = "Grandparent"
    case other = "Other"
}

struct FamilyMember: Identifiable, Codable, Hashable {
    let id: UUID
    var linkedUserID: UUID?
    var fullName: String
    var relationship: Relationship
    var accentName: String
    var isCurrentUser: Bool
    var isDependent: Bool
    var isSharingWithHousehold: Bool
    var sharing: SharingPreferences
    var hasDoctorAccess: Bool
    var snapshot: HealthSnapshot
    var symptoms: [SymptomLog]
    var medications: [MedicationSummary]
    var records: [MedicalRecordSummary]
    var updates: [UpdateItem]

    var shortName: String {
        fullName.components(separatedBy: " ").first ?? fullName
    }

    var initials: String {
        let parts = fullName.split(separator: " ")
        return parts.prefix(2).compactMap(\.first).map(String.init).joined()
    }

    var accessKind: PersonAccessKind {
        if isCurrentUser { return .ownedAccount }
        if isDependent { return .managedDependent }
        return .sharedAdult
    }

    var canConnectAppleHealth: Bool {
        isCurrentUser && !isDependent && linkedUserID != nil
    }

    var sharingSummary: String {
        sharing.enabledCategories.isEmpty ? "Private account" : sharing.enabledCategories.joined(separator: ", ")
    }

    var accent: Color {
        switch accentName {
        case "lavender": AppColor.lavender
        case "blue": AppColor.blue
        case "peach": AppColor.peach
        case "green": AppColor.green
        default: AppColor.mint
        }
    }
}

enum PersonAccessKind: String, Codable, Hashable {
    case ownedAccount
    case sharedAdult
    case managedDependent

    var title: String {
        switch self {
        case .ownedAccount: "Your private account"
        case .sharedAdult: "Shared by their account"
        case .managedDependent: "Managed dependant"
        }
    }
}

struct SharingPreferences: Codable, Hashable {
    var shareSummary: Bool = false
    var shareMetrics: Bool = false
    var shareSymptoms: Bool = false
    var shareMedications: Bool = false
    var shareConditions: Bool = false
    var shareRecords: Bool = false
    var shareAlerts: Bool = false

    var enabledCategories: [String] {
        var categories: [String] = []
        if shareSummary { categories.append("Summary") }
        if shareMetrics { categories.append("Metrics") }
        if shareSymptoms { categories.append("Symptoms") }
        if shareMedications { categories.append("Medications") }
        if shareConditions { categories.append("Conditions") }
        if shareRecords { categories.append("Records") }
        if shareAlerts { categories.append("Alerts") }
        return categories
    }

    static let privateAdult = SharingPreferences()
    static let summaryAndMetrics = SharingPreferences(shareSummary: true, shareMetrics: true)
    static let recordsOnly = SharingPreferences(shareRecords: true)
    static let dependantDefault = SharingPreferences(
        shareSummary: true,
        shareMetrics: true,
        shareSymptoms: true,
        shareMedications: true,
        shareConditions: true,
        shareRecords: false,
        shareAlerts: true
    )
}

struct HealthSnapshot: Codable, Hashable {
    var sleepScore: Int
    var activityScore: Int
    var recoveryScore: Int
    var sleepMinutes: Int
    var steps: Int
    var exerciseMinutes: Int
    var restingHeartRate: Int
    var hrv: Int
    var lastSync: Date?
    var sevenDaySteps: [Double]
    var sevenDaySleep: [Double]
}

struct SymptomLog: Identifiable, Codable, Hashable {
    let id: UUID
    var title: String
    var severity: Int
    var occurredAt: Date
    var note: String
}

struct MedicationSummary: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var dosage: String
    var adherenceText: String
    var isOnTrack: Bool
}

struct MedicalRecordSummary: Identifiable, Codable, Hashable {
    let id: UUID
    var title: String
    var kind: String
    var date: Date
}

struct UpdateItem: Identifiable, Codable, Hashable {
    let id: UUID
    var title: String
    var detail: String
    var systemImage: String
    var tintName: String

    var tint: Color {
        switch tintName {
        case "lavender": AppColor.lavender
        case "blue": AppColor.blue
        case "peach": AppColor.peach
        case "green": AppColor.green
        default: AppColor.mint
        }
    }
}

extension FamilyMember {
    static let previewHousehold: [FamilyMember] = [
        FamilyMember(
            id: UUID(uuidString: "80E2D921-8474-491B-8B9F-2C6DB195D9E0")!,
            linkedUserID: UUID(uuidString: "1D89F839-7F60-4F11-850F-8270C058C517")!,
            fullName: "Adhiraj Dogra",
            relationship: .selfProfile,
            accentName: "blue",
            isCurrentUser: true,
            isDependent: false,
            isSharingWithHousehold: false,
            sharing: .privateAdult,
            hasDoctorAccess: false,
            snapshot: HealthSnapshot(
                sleepScore: 82,
                activityScore: 76,
                recoveryScore: 79,
                sleepMinutes: 438,
                steps: 8420,
                exerciseMinutes: 34,
                restingHeartRate: 58,
                hrv: 64,
                lastSync: .now.addingTimeInterval(-3600),
                sevenDaySteps: [6200, 8100, 7400, 9200, 5800, 10400, 8420],
                sevenDaySleep: [410, 450, 398, 462, 430, 486, 438]
            ),
            symptoms: [
                SymptomLog(id: UUID(), title: "Mild headache", severity: 3, occurredAt: .now.addingTimeInterval(-7200), note: "Settled after lunch")
            ],
            medications: [
                MedicationSummary(id: UUID(), name: "Vitamin D", dosage: "1000 IU", adherenceText: "6 of 7 days", isOnTrack: true)
            ],
            records: [
                MedicalRecordSummary(id: UUID(), title: "Annual blood panel", kind: "Pathology", date: .now.addingTimeInterval(-86400 * 18))
            ],
            updates: [
                UpdateItem(id: UUID(), title: "Apple Health synced", detail: "Steps, sleep and heart trends refreshed", systemImage: "heart.text.square.fill", tintName: "blue")
            ]
        ),
        FamilyMember(
            id: UUID(uuidString: "0AE208C8-35B7-4EF3-AAB6-66F54A95648C")!,
            linkedUserID: UUID(uuidString: "C97E66C4-7B48-4640-9A6D-68D29E05F5AD")!,
            fullName: "Mum Dogra",
            relationship: .parent,
            accentName: "peach",
            isCurrentUser: false,
            isDependent: false,
            isSharingWithHousehold: true,
            sharing: .summaryAndMetrics,
            hasDoctorAccess: true,
            snapshot: HealthSnapshot(
                sleepScore: 88,
                activityScore: 63,
                recoveryScore: 84,
                sleepMinutes: 476,
                steps: 5340,
                exerciseMinutes: 22,
                restingHeartRate: 62,
                hrv: 51,
                lastSync: .now.addingTimeInterval(-5400),
                sevenDaySteps: [4200, 5100, 3800, 6100, 5900, 4700, 5340],
                sevenDaySleep: [460, 482, 438, 490, 470, 501, 476]
            ),
            symptoms: [
                SymptomLog(id: UUID(), title: "Knee stiffness", severity: 4, occurredAt: .now.addingTimeInterval(-86400), note: "After morning walk")
            ],
            medications: [
                MedicationSummary(id: UUID(), name: "Metformin", dosage: "500 mg", adherenceText: "Taken today", isOnTrack: true),
                MedicationSummary(id: UUID(), name: "Calcium", dosage: "1 tablet", adherenceText: "Missed yesterday", isOnTrack: false)
            ],
            records: [
                MedicalRecordSummary(id: UUID(), title: "GP referral", kind: "Referral", date: .now.addingTimeInterval(-86400 * 9))
            ],
            updates: [
                UpdateItem(id: UUID(), title: "Medication check-in", detail: "Calcium was missed yesterday", systemImage: "pills.fill", tintName: "peach"),
                UpdateItem(id: UUID(), title: "Doctor access active", detail: "Dr Mehta can view metrics and medications", systemImage: "stethoscope", tintName: "green")
            ]
        ),
        FamilyMember(
            id: UUID(uuidString: "7A64D64E-55A4-4906-B8BF-EBAF4D48615B")!,
            linkedUserID: nil,
            fullName: "Dad Dogra",
            relationship: .parent,
            accentName: "green",
            isCurrentUser: false,
            isDependent: true,
            isSharingWithHousehold: true,
            sharing: .dependantDefault,
            hasDoctorAccess: false,
            snapshot: HealthSnapshot(
                sleepScore: 74,
                activityScore: 81,
                recoveryScore: 72,
                sleepMinutes: 402,
                steps: 9630,
                exerciseMinutes: 41,
                restingHeartRate: 60,
                hrv: 55,
                lastSync: .now.addingTimeInterval(-10800),
                sevenDaySteps: [7400, 8200, 9100, 8800, 10100, 6800, 9630],
                sevenDaySleep: [390, 420, 405, 435, 398, 416, 402]
            ),
            symptoms: [],
            medications: [
                MedicationSummary(id: UUID(), name: "Atorvastatin", dosage: "10 mg", adherenceText: "7 of 7 days", isOnTrack: true)
            ],
            records: [],
            updates: [
                UpdateItem(id: UUID(), title: "Activity steady", detail: "Steps stayed close to the weekly average", systemImage: "figure.walk", tintName: "green")
            ]
        )
    ]
}
