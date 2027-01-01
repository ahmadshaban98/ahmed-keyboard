import Foundation
import Security

/// Keeps the person's own Claude key in the iPhone's Keychain.
enum KeyStore {
    private static let item: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "claude-key",
        kSecAttrAccount as String: "claude-key",
    ]

    static var key: String? {
        var query = item
        query[kSecReturnData as String] = true
        var found: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &found) == errSecSuccess, let data = found as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    /// False when it is not a Claude key or the iPhone would not keep it.
    static func save(_ text: String) -> Bool {
        let key = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard key.hasPrefix("sk-ant-"), !key.contains(where: \.isWhitespace) else { return false }
        remove()
        var new = item
        new[kSecValueData as String] = Data(key.utf8)
        new[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        return SecItemAdd(new as CFDictionary, nil) == errSecSuccess
    }

    static func remove() {
        SecItemDelete(item as CFDictionary)
    }
}
