// KeychainService.swift
// Безпечне зберігання токена Monobank у Keychain.
// Використовує kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly —
// токен доступний після першого розблокування пристрою, не синхронізується через iCloud.
// ВАЖЛИВО: нічого не логуємо — ні токен, ні статуси OSStatus.

import Foundation
import Security

/// Сервіс роботи з Keychain для токена Monobank.
/// `nonisolated` — потокобезпечний (Keychain API), доступний з будь-якого контексту.
nonisolated final class KeychainService: Sendable {

    // MARK: - Константи

    private enum Keys {
        static let service = "ua.financeapp.monobank"
        static let account = "monobank-personal-token"
    }

    // MARK: - Singleton

    static let shared = KeychainService()
    private init() {}

    // MARK: - Публічний API

    /// Зберігає токен у Keychain. Перезаписує якщо вже існує.
    /// - Parameter token: персональний токен Monobank
    /// - Returns: true якщо збережено успішно
    @discardableResult
    func save(token: String) -> Bool {
        guard let data = token.data(using: .utf8) else { return false }

        // Спочатку видаляємо попереднє значення (upsert-поведінка)
        deleteToken()

        let query: [CFString: Any] = [
            kSecClass:                 kSecClassGenericPassword,
            kSecAttrService:           Keys.service,
            kSecAttrAccount:           Keys.account,
            kSecValueData:             data,
            kSecAttrAccessible:        kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
            kSecAttrSynchronizable:    kCFBooleanFalse as Any,
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        return status == errSecSuccess
    }

    /// Зчитує токен з Keychain.
    /// - Returns: токен або nil якщо не знайдено
    func readToken() -> String? {
        let query: [CFString: Any] = [
            kSecClass:              kSecClassGenericPassword,
            kSecAttrService:        Keys.service,
            kSecAttrAccount:        Keys.account,
            kSecReturnData:         kCFBooleanTrue as Any,
            kSecMatchLimit:         kSecMatchLimitOne,
            kSecAttrSynchronizable: kCFBooleanFalse as Any,
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let token = String(data: data, encoding: .utf8)
        else { return nil }

        return token
    }

    /// Видаляє токен з Keychain.
    /// - Returns: true якщо видалено або не існувало
    @discardableResult
    func deleteToken() -> Bool {
        let query: [CFString: Any] = [
            kSecClass:              kSecClassGenericPassword,
            kSecAttrService:        Keys.service,
            kSecAttrAccount:        Keys.account,
            kSecAttrSynchronizable: kCFBooleanFalse as Any,
        ]

        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }
}
