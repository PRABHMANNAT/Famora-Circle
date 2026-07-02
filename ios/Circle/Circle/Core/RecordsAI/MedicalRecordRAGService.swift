import Foundation

struct MedicalRecordRAGService: MedicalRecordRAGProviding {
    let environment: SupabaseEnvironment
    let accessTokenProvider: @Sendable () async throws -> String
    var urlSession: URLSession = .shared

    func ask(_ requestBody: MedicalRAGRequest) async throws -> MedicalRAGResponse {
        let url = environment.url.appending(path: "functions/v1/medical-rag")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(try await accessTokenProvider())", forHTTPHeaderField: "Authorization")

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        request.httpBody = try encoder.encode(requestBody)

        let (data, response) = try await urlSession.data(for: request)
        try RecordsAIServiceError.validate(response: response)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(MedicalRAGResponse.self, from: data)
    }
}

enum RecordsAIServiceError: LocalizedError, Equatable {
    case unauthorized
    case forbidden
    case notFound
    case tooLarge
    case invalidRequest
    case rateLimited
    case server
    case notConfigured(String)

    var errorDescription: String? {
        switch self {
        case .unauthorized: "Sign in is required."
        case .forbidden: "You do not have access to these records."
        case .notFound: "This record is no longer available."
        case .tooLarge: "This request is too large."
        case .invalidRequest: "The records request could not be processed."
        case .rateLimited: "Circle is busy. Please try again shortly."
        case .server: "Circle Records is unavailable right now."
        case .notConfigured(let message): message
        }
    }

    static func validate(response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else { return }
        switch http.statusCode {
        case 200..<300:
            return
        case 401:
            throw RecordsAIServiceError.unauthorized
        case 403:
            throw RecordsAIServiceError.forbidden
        case 404:
            throw RecordsAIServiceError.notFound
        case 413:
            throw RecordsAIServiceError.tooLarge
        case 422:
            throw RecordsAIServiceError.invalidRequest
        case 429:
            throw RecordsAIServiceError.rateLimited
        default:
            throw RecordsAIServiceError.server
        }
    }
}
