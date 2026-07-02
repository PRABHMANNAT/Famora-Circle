import Foundation

enum MedicalRecordIngestionStatus: String, Codable, CaseIterable, Sendable {
    case uploaded
    case queued
    case extracting
    case chunking
    case embedding
    case ready
    case failed
    case deleting

    var displayName: String {
        switch self {
        case .uploaded: "Uploading"
        case .queued: "Preparing"
        case .extracting: "Reading"
        case .chunking: "Preparing"
        case .embedding: "Indexing"
        case .ready: "Ready to ask"
        case .failed: "Couldn't process"
        case .deleting: "Deleting"
        }
    }
}

enum MedicalRecordProcessingState: Equatable, Sendable {
    case uploading(progress: Double)
    case preparing(progress: Double)
    case ready
    case failed(message: String)
}

struct MedicalRecordPage: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    var recordID: UUID
    var personID: UUID
    var pageNumber: Int
    var extractedText: String
    var extractionConfidence: Double?
    var extractionMethod: String

    enum CodingKeys: String, CodingKey {
        case id
        case recordID = "record_id"
        case personID = "person_id"
        case pageNumber = "page_number"
        case extractedText = "extracted_text"
        case extractionConfidence = "extraction_confidence"
        case extractionMethod = "extraction_method"
    }
}

struct MedicalRecordChunkReference: Identifiable, Codable, Equatable, Sendable {
    var id: UUID
    var recordID: UUID
    var recordTitle: String
    var pageStart: Int?
    var pageEnd: Int?
    var excerpt: String

    enum CodingKeys: String, CodingKey {
        case id = "chunk_id"
        case recordID = "record_id"
        case recordTitle = "record_title"
        case pageStart = "page_start"
        case pageEnd = "page_end"
        case excerpt
    }
}

enum RecordQuestionScope: String, Codable, CaseIterable, Sendable {
    case allRecords = "all_records"
    case selectedRecords = "selected_records"
    case latestRecord = "latest_record"

    var title: String {
        switch self {
        case .allRecords: "My records"
        case .selectedRecords: "Selected records"
        case .latestRecord: "Latest report"
        }
    }
}

struct MedicalRAGRequest: Codable, Equatable, Sendable {
    var personID: UUID
    var question: String
    var recordIDs: [UUID]?
    var threadID: UUID?
    var scope: RecordQuestionScope
    var timezone: String

    enum CodingKeys: String, CodingKey {
        case personID = "person_id"
        case question
        case recordIDs = "record_ids"
        case threadID = "thread_id"
        case scope
        case timezone
    }
}

struct MedicalRAGResponse: Codable, Equatable, Sendable {
    enum AnswerStatus: String, Codable, Sendable {
        case supported
        case partiallySupported = "partially_supported"
        case notFound = "not_found"
    }

    var answer: String
    var answerStatus: AnswerStatus
    var citations: [MedicalRAGCitation]
    var limitations: [String]
    var followUpQuestions: [String]
    var suggestedActions: [MedicalRAGSuggestedAction]

    enum CodingKeys: String, CodingKey {
        case answer
        case answerStatus = "answer_status"
        case citations
        case limitations
        case followUpQuestions = "follow_up_questions"
        case suggestedActions = "suggested_actions"
    }
}

struct MedicalRAGCitation: Identifiable, Codable, Equatable, Sendable {
    var id: String { sourceID }
    var sourceID: String
    var recordID: UUID
    var recordTitle: String
    var documentDate: String?
    var documentType: String?
    var pageNumber: Int?
    var pageEnd: Int?
    var excerpt: String

    enum CodingKeys: String, CodingKey {
        case sourceID = "source_id"
        case recordID = "record_id"
        case recordTitle = "record_title"
        case documentDate = "document_date"
        case documentType = "document_type"
        case pageNumber = "page_number"
        case pageEnd = "page_end"
        case excerpt
    }
}

struct MedicalRAGSuggestedAction: Codable, Equatable, Sendable {
    enum ActionType: String, Codable, Sendable {
        case openRecord = "open_record"
        case compareRecords = "compare_records"
        case askFollowUp = "ask_follow_up"
        case none
    }

    var type: ActionType
    var label: String
    var recordID: UUID?
    var pageNumber: Int?

    enum CodingKeys: String, CodingKey {
        case type
        case label
        case recordID = "record_id"
        case pageNumber = "page_number"
    }
}

struct MedicalRecordAIItem: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    var personID: UUID
    var title: String
    var kind: String
    var recordedOn: Date?
    var providerName: String?
    var mimeType: String?
    var ingestionStatus: MedicalRecordIngestionStatus
    var ingestionProgress: Int
    var errorMessage: String?
    var pageCount: Int?

    enum CodingKeys: String, CodingKey {
        case id
        case personID = "person_id"
        case title
        case kind
        case recordedOn = "recorded_on"
        case providerName = "provider_name"
        case mimeType = "mime_type"
        case ingestionStatus = "ingestion_status"
        case ingestionProgress = "ingestion_progress"
        case errorMessage = "ingestion_error_message"
        case pageCount = "page_count"
    }
}

extension MedicalRecordAIItem {
    static func previewItems(for personID: UUID) -> [MedicalRecordAIItem] {
        [
            MedicalRecordAIItem(
                id: UUID(uuidString: "A7F04859-36D8-4C58-9E66-7B305DB08967")!,
                personID: personID,
                title: "Annual blood panel",
                kind: "pathology",
                recordedOn: Calendar.current.date(byAdding: .day, value: -18, to: .now),
                providerName: "Swasth Labs",
                mimeType: "application/pdf",
                ingestionStatus: .ready,
                ingestionProgress: 100,
                errorMessage: nil,
                pageCount: 4
            ),
            MedicalRecordAIItem(
                id: UUID(uuidString: "19B62D13-A8F4-4324-8E66-69AA7B193D82")!,
                personID: personID,
                title: "GP referral",
                kind: "referral",
                recordedOn: Calendar.current.date(byAdding: .day, value: -9, to: .now),
                providerName: "Dogra Family Clinic",
                mimeType: "image/png",
                ingestionStatus: .embedding,
                ingestionProgress: 72,
                errorMessage: nil,
                pageCount: 1
            )
        ]
    }
}
