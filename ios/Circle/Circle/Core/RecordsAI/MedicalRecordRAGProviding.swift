import Foundation

protocol MedicalRecordRAGProviding: Sendable {
    func ask(_ request: MedicalRAGRequest) async throws -> MedicalRAGResponse
}
