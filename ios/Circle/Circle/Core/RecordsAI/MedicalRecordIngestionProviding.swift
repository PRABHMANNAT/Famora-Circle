import Foundation

protocol MedicalRecordIngestionProviding: Sendable {
    func startIngestion(recordID: UUID) async throws
    func retryIngestion(recordID: UUID) async throws
    func deleteRecord(recordID: UUID) async throws
}
