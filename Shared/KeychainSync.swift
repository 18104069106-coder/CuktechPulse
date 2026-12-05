import Foundation
import Security

public enum SharedKeychain {
    private static let serviceName = "com.cuktech.pulse.sharedconfig"
    private static let sharedSuffix = "com.cuktech.pulse.shared"

    /// Dynamically discovers the provisioning profile's `<TeamID>` prefix at runtime.
    /// On wildcard enterprise profiles (`<TeamID>.*`), both the main app and widget extension
    /// automatically share access to `<TeamID>.com.cuktech.pulse.shared` with zero custom entitlements.
    private static func sharedAccessGroup() -> String? {
        let probeService = "com.cuktech.pulse.teamprobe"
        let probeAccount = "probe"
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: probeService,
            kSecAttrAccount as String: probeAccount,
            kSecReturnAttributes as String: true,
        ]

        var result: CFTypeRef?
        var status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound {
            var addQuery = query
            addQuery[kSecValueData as String] = Data([1])
            addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            status = SecItemAdd(addQuery as CFDictionary, &result)
        }

        guard status == errSecSuccess,
              let attrs = result as? [String: Any],
              let group = attrs[kSecAttrAccessGroup as String] as? String,
              let dotIdx = group.firstIndex(of: ".")
        else {
            return nil
        }

        let teamID = String(group[..<dotIdx])
        guard !teamID.isEmpty else { return nil }
        return "\(teamID).\(sharedSuffix)"
    }

    public static func string(forKey key: String) -> String? {
        guard let group = sharedAccessGroup() else { return nil }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccessGroup as String: group,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var dataRef: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &dataRef)
        guard status == errSecSuccess, let data = dataRef as? Data else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

    @discardableResult
    public static func set(_ value: String, forKey key: String) -> Bool {
        guard let group = sharedAccessGroup(),
              let data = value.data(using: .utf8)
        else {
            return false
        }

        let baseQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccessGroup as String: group,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: key,
        ]
        SecItemDelete(baseQuery as CFDictionary)

        var addQuery = baseQuery
        addQuery[kSecValueData as String] = data
        addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        let status = SecItemAdd(addQuery as CFDictionary, nil)
        return status == errSecSuccess
    }
}
