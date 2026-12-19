import Combine
import Foundation
import Security

struct APICredentials: Sendable {
    let userID: String
    let apiKey: String
}

@MainActor
final class APISettings: ObservableObject {
    @Published private(set) var userID: String
    @Published private(set) var apiKey: String
    @Published private(set) var keychainError: String?

    var isConfigured: Bool {
        !userID.isEmpty && !apiKey.isEmpty
    }

    init() {
        userID = UserDefaults.standard.string(forKey: "rule34UserID") ?? ""
        do {
            apiKey = try APIKeychain.read() ?? ""
        } catch {
            apiKey = ""
            keychainError = error.localizedDescription
        }
    }

    func save(userID: String, apiKey: String) throws {
        let trimmedUserID = userID.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedAPIKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedUserID.isEmpty, !trimmedAPIKey.isEmpty else {
            throw APISettingsError.missingCredentials
        }

        try APIKeychain.save(trimmedAPIKey)
        UserDefaults.standard.set(trimmedUserID, forKey: "rule34UserID")
        self.userID = trimmedUserID
        self.apiKey = trimmedAPIKey
        keychainError = nil
    }

    func credentials() -> APICredentials? {
        guard isConfigured else { return nil }
        return APICredentials(userID: userID, apiKey: apiKey)
    }
}

private enum APIKeychain {
    private static let service = "com.rule34browser.api"
    private static let account = "api-key"

    static func read() throws -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data,
              let value = String(data: data, encoding: .utf8) else {
            throw APIKeychainError.status(status)
        }
        return value
    }

    static func save(_ value: String) throws {
        let identity: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let attributes: [String: Any] = [
            kSecValueData as String: Data(value.utf8)
        ]

        let updateStatus = SecItemUpdate(identity as CFDictionary, attributes as CFDictionary)
        if updateStatus == errSecItemNotFound {
            var item = identity
            item.merge(attributes) { _, new in new }
            let addStatus = SecItemAdd(item as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                throw APIKeychainError.status(addStatus)
            }
        } else if updateStatus != errSecSuccess {
            throw APIKeychainError.status(updateStatus)
        }
    }
}

private enum APIKeychainError: LocalizedError {
    case status(OSStatus)

    var errorDescription: String? {
        switch self {
        case .status(let status):
            return "Couldn't access the API key in Keychain (error \(status))."
        }
    }
}

enum APISettingsError: LocalizedError {
    case missingCredentials

    var errorDescription: String? {
        "Enter both your Rule34 user ID and API key."
    }
}
