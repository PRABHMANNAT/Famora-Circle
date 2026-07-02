import Foundation

struct MedicalRecordIngestionService: MedicalRecordIngestionProviding {
    let environment: SupabaseEnvironment
    let accessTokenProvider: @Sendable () async throws -> String
    var urlSession: URLSession = .shared

    func startIngestion(recordID: UUID) async throws {
        try await invoke(recordID: recordID)
    }

    func retryIngestion(recordID: UUID) async throws {
        try await invoke(recordID: recordID)
    }

    func deleteRecord(recordID: UUID) async throws {
        let url = environment.url.appending(path: "functions/v1/medical-record-file")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(try await accessTokenProvider())", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(DeleteRecordRequest(recordID: recordID))

        let (_, response) = try await urlSession.data(for: request)
        try RecordsAIServiceError.validate(response: response)
    }

    private func invoke(recordID: UUID) async throws {
        let url = environment.url.appending(path: "functions/v1/ingest-medical-record")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(try await accessTokenProvider())", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(["record_id": recordID.uuidString])

        let (_, response) = try await urlSession.data(for: request)
        try RecordsAIServiceError.validate(response: response)
    }
}

private struct DeleteRecordRequest: Encodable {
    let action = "delete"
    let recordID: UUID

    enum CodingKeys: String, CodingKey {
        case action
        case recordID = "record_id"
    }
}
