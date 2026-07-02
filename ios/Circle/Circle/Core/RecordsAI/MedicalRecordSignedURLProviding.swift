import Foundation

protocol MedicalRecordSignedURLProviding: Sendable {
    func signedURL(recordID: UUID, pageNumber: Int?) async throws -> URL
}

struct MedicalRecordSignedURLService: MedicalRecordSignedURLProviding {
    let environment: SupabaseEnvironment
    let accessTokenProvider: @Sendable () async throws -> String
    var urlSession: URLSession = .shared

    func signedURL(recordID: UUID, pageNumber: Int?) async throws -> URL {
        let url = environment.url.appending(path: "functions/v1/medical-record-file")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(try await accessTokenProvider())", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(SignedURLRequest(recordID: recordID, pageNumber: pageNumber))

        let (data, response) = try await urlSession.data(for: request)
        try RecordsAIServiceError.validate(response: response)
        let payload = try JSONDecoder().decode(SignedURLResponse.self, from: data)
        guard let signedURL = URL(string: payload.signedURL) else {
            throw RecordsAIServiceError.server
        }
        return signedURL
    }
}

struct MockMedicalRecordSignedURLProvider: MedicalRecordSignedURLProviding {
    func signedURL(recordID: UUID, pageNumber: Int?) async throws -> URL {
        _ = (recordID, pageNumber)
        return URL(string: "https://example.invalid/private-medical-record")!
    }
}

private struct SignedURLRequest: Encodable {
    let action = "signed_url"
    let recordID: UUID
    let pageNumber: Int?

    enum CodingKeys: String, CodingKey {
        case action
        case recordID = "record_id"
        case pageNumber = "page_number"
    }
}

private struct SignedURLResponse: Decodable {
    let signedURL: String

    enum CodingKeys: String, CodingKey {
        case signedURL = "signed_url"
    }
}
