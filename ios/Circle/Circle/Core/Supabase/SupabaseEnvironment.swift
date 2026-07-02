import Foundation

struct SupabaseEnvironment: Equatable {
    let url: URL
    let anonKey: String

    static func load() throws -> SupabaseEnvironment {
        guard
            let urlString = ProcessInfo.processInfo.environment["SUPABASE_URL"],
            let url = URL(string: urlString),
            let anonKey = ProcessInfo.processInfo.environment["SUPABASE_ANON_KEY"],
            !anonKey.isEmpty
        else {
            throw ConfigurationError.missingSupabaseEnvironment
        }

        return SupabaseEnvironment(url: url, anonKey: anonKey)
    }

    enum ConfigurationError: LocalizedError {
        case missingSupabaseEnvironment

        var errorDescription: String? {
            "Set SUPABASE_URL and SUPABASE_ANON_KEY outside source control before enabling the backend."
        }
    }
}
