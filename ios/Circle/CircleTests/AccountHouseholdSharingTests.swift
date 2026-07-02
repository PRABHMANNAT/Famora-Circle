import XCTest
@testable import Circle

final class AccountHouseholdSharingTests: XCTestCase {
    func testTwoAdultsHaveSeparateLinkedAccounts() {
        let currentUser = FamilyMember.previewHousehold[0]
        let otherAdult = FamilyMember.previewHousehold[1]

        XCTAssertNotNil(currentUser.linkedUserID)
        XCTAssertNotNil(otherAdult.linkedUserID)
        XCTAssertNotEqual(currentUser.linkedUserID, otherAdult.linkedUserID)
        XCTAssertEqual(currentUser.accessKind, .ownedAccount)
        XCTAssertEqual(otherAdult.accessKind, .sharedAdult)
    }

    func testMetricsSharingDoesNotExposeRecords() {
        let otherAdult = FamilyMember.previewHousehold[1]

        XCTAssertTrue(otherAdult.sharing.shareSummary)
        XCTAssertTrue(otherAdult.sharing.shareMetrics)
        XCTAssertFalse(otherAdult.sharing.shareRecords)
    }

    func testDependentIsUnlinkedManagedProfile() {
        let dependent = FamilyMember.previewHousehold[2]

        XCTAssertNil(dependent.linkedUserID)
        XCTAssertTrue(dependent.isDependent)
        XCTAssertEqual(dependent.accessKind, .managedDependent)
    }

    func testAppleHealthCanOnlyConnectForCurrentLinkedAdult() {
        let currentUser = FamilyMember.previewHousehold[0]
        let otherAdult = FamilyMember.previewHousehold[1]
        let dependent = FamilyMember.previewHousehold[2]

        XCTAssertTrue(currentUser.canConnectAppleHealth)
        XCTAssertFalse(otherAdult.canConnectAppleHealth)
        XCTAssertFalse(dependent.canConnectAppleHealth)
    }
}
