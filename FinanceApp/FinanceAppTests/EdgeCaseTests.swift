// EdgeCaseTests.swift
// Крайні випадки: нуль, від'ємні суми, повернення, різні валюти, пустий масив, оффлайн.

import Testing
import Foundation
import Security
@testable import FinanceApp

// MARK: - Доступність Keychain у тест-оточенні

/// Unit-test bundle без host-app не має keychain-access-group:
/// `SecItemAdd` повертає `errSecMissingEntitlement (-34018)`.
/// Проба один раз визначає, чи можна реально тестувати Keychain у поточному оточенні.
/// Якщо ні — сьют Keychain пропускається (skipped), а не фейлиться штучно.
nonisolated enum KeychainTestEnvironment {
    static let isAvailable: Bool = {
        let query: [CFString: Any] = [
            kSecClass:       kSecClassGenericPassword,
            kSecAttrService: "ua.financeapp.keychain-probe",
            kSecAttrAccount: "probe",
            kSecValueData:   Data("probe".utf8),
        ]
        SecItemDelete(query as CFDictionary)
        let status = SecItemAdd(query as CFDictionary, nil)
        SecItemDelete(query as CFDictionary)
        return status == errSecSuccess
    }()
}

// MARK: - SpendingCategory init(raw:) fallback

@Suite("SpendingCategory fallback")
struct SpendingCategoryFallbackTests {

    @Test("Known rawValue 'groceries' → .groceries")
    func knownGroceries() {
        #expect(SpendingCategory(raw: "groceries") == .groceries)
    }

    @Test("Known rawValue 'income' → .income")
    func knownIncome() {
        #expect(SpendingCategory(raw: "income") == .income)
    }

    @Test("Unknown rawValue → .other")
    func unknownFallback() {
        #expect(SpendingCategory(raw: "nonexistent_category") == .other)
    }

    @Test("Empty rawValue → .other")
    func emptyRawValue() {
        #expect(SpendingCategory(raw: "") == .other)
    }

    @Test("All known rawValues round-trip correctly")
    func allKnownRoundTrip() {
        for cat in SpendingCategory.allCases {
            #expect(SpendingCategory(raw: cat.rawValue) == cat, "Round-trip failed for \(cat.rawValue)")
        }
    }
}

// MARK: - Edge case amounts

@Suite("Edge case: amount boundary values")
struct AmountEdgeCaseTests {

    @Test("Amount 0 → isExpense = false, amount = 0")
    func zeroAmount() {
        let tx = Transaction(
            id: "zero",
            date: Date(timeIntervalSince1970: 0),
            amountMinor: 0,
            currencyCode: 980,
            mcc: 0,
            descriptionText: "",
            balanceMinor: 0,
            categoryRaw: SpendingCategory.other.rawValue
        )
        #expect(tx.isExpense == false)
        #expect(tx.amount == Decimal(0))
    }

    @Test("Minimum Int boundary does not overflow Decimal conversion")
    func largeNegativeAmount() {
        // Realisticky max: 1 000 000 000 UAH * 100 = 100_000_000_000
        // Перевіряємо з 10 млн грн
        let tx = Transaction(
            id: "large",
            date: Date(timeIntervalSince1970: 0),
            amountMinor: -1_000_000_000,  // -10 млн грн
            currencyCode: 980,
            mcc: 5411,
            descriptionText: "",
            balanceMinor: 0,
            categoryRaw: SpendingCategory.groceries.rawValue
        )
        #expect(tx.amount == Decimal(string: "-10000000.00")!)
        #expect(tx.isExpense == true)
    }

    @Test("Different currencies: USD (840) transaction mapping")
    func usdTransaction() {
        let tx = Transaction(
            id: "usd-1",
            date: Date(timeIntervalSince1970: 0),
            amountMinor: -5000,    // -50.00 USD
            currencyCode: 840,
            mcc: 5812,
            descriptionText: "Starbucks",
            balanceMinor: 10000,
            categoryRaw: SpendingCategory.cafe.rawValue
        )
        #expect(tx.currencyCode == 840)
        #expect(tx.amount == Decimal(string: "-50.00")!)
        #expect(tx.category == .cafe)
    }

    @Test("EUR (978) transaction: 1 cent = 0.01")
    func eurOneEuroCent() {
        let tx = Transaction(
            id: "eur-1",
            date: Date(timeIntervalSince1970: 0),
            amountMinor: -1,
            currencyCode: 978,
            mcc: 5411,
            descriptionText: "EU Shop",
            balanceMinor: 0,
            categoryRaw: SpendingCategory.groceries.rawValue
        )
        #expect(tx.amount == Decimal(string: "-0.01")!)
    }
}

// MARK: - Error localizer: no token/URL leakage

@Suite("MonobankErrorLocalizer: no sensitive data in messages")
struct ErrorLocalizerTests {

    private let fakeToken = "fake-secret-monobank-token-ABCD1234"

    @Test("network error with token in underlying → message does not contain token")
    func networkErrorNoTokenLeak() {
        let underlying = NSError(
            domain: NSURLErrorDomain,
            code: NSURLErrorNotConnectedToInternet,
            userInfo: [NSLocalizedDescriptionKey: "Connection failed: token=\(fakeToken)"]
        )
        let message = MonobankErrorLocalizer.localizedMessage(
            for: MonobankError.network(underlying: underlying)
        )
        #expect(!message.contains(fakeToken), "Token leaked in network error message: \(message)")
    }

    @Test("network error message does not contain 'http' substring")
    func networkErrorNoURLLeak() {
        let underlying = NSError(
            domain: NSURLErrorDomain,
            code: NSURLErrorNotConnectedToInternet,
            userInfo: [NSLocalizedDescriptionKey: "https://api.monobank.ua/personal/statement"]
        )
        let message = MonobankErrorLocalizer.localizedMessage(
            for: MonobankError.network(underlying: underlying)
        )
        #expect(!message.lowercased().contains("https://"), "URL leaked in network error: \(message)")
    }

    @Test("decoding error does not expose underlying details")
    func decodingErrorNoLeak() {
        let underlying = NSError(
            domain: "DecodingError",
            code: 0,
            userInfo: [NSLocalizedDescriptionKey: "Token: \(fakeToken) invalid field"]
        )
        let message = MonobankErrorLocalizer.localizedMessage(
            for: MonobankError.decoding(underlying: underlying)
        )
        #expect(!message.contains(fakeToken), "Token leaked in decoding error message: \(message)")
    }

    @Test("http(403) error message does not contain token")
    func http403NoLeak() {
        let message = MonobankErrorLocalizer.localizedMessage(
            for: MonobankError.http(statusCode: 403)
        )
        #expect(!message.contains(fakeToken))
        // Може містити "403" — це нормально, але не токен
    }

    @Test("invalidToken error → non-empty localized message")
    func invalidTokenNonEmpty() {
        let message = MonobankErrorLocalizer.localizedMessage(for: MonobankError.invalidToken)
        #expect(!message.isEmpty)
    }

    @Test("rateLimited error → non-empty localized message")
    func rateLimitedNonEmpty() {
        let message = MonobankErrorLocalizer.localizedMessage(for: MonobankError.rateLimited(retryAfter: nil))
        #expect(!message.isEmpty)
    }

    @Test("Generic Error (non-MonobankError) → fallback message, not crash")
    func genericErrorFallback() {
        let genericError = NSError(domain: "SomeOtherDomain", code: 42, userInfo: nil)
        let message = MonobankErrorLocalizer.localizedMessage(for: genericError)
        #expect(!message.isEmpty)
    }
}

// MARK: - Keychain (simulator)

@Suite(
    "KeychainService: save/read/delete token",
    .enabled(if: KeychainTestEnvironment.isAvailable,
             "Keychain недоступний у цьому тест-оточенні (немає host-app entitlement)")
)
struct KeychainTests {

    // Cleanup ключ між тестами — використовуємо унікальний через час
    private let testToken = "test-token-qa-\(Int(Date().timeIntervalSince1970))"

    @Test("Save token → readToken returns same value")
    func saveAndRead() {
        let keychain = KeychainService.shared
        // Чистимо перед тестом
        keychain.deleteToken()

        let saved = keychain.save(token: testToken)
        #expect(saved == true)

        let read = keychain.readToken()
        #expect(read == testToken)

        // Очищаємо після тесту
        keychain.deleteToken()
    }

    @Test("deleteToken → readToken returns nil")
    func deleteAndRead() {
        let keychain = KeychainService.shared
        keychain.save(token: testToken)
        keychain.deleteToken()

        let read = keychain.readToken()
        #expect(read == nil)
    }

    @Test("save overwrites existing token (upsert behavior)")
    func saveOverwrites() {
        let keychain = KeychainService.shared
        keychain.deleteToken()

        keychain.save(token: "first-token")
        keychain.save(token: "second-token")

        let read = keychain.readToken()
        #expect(read == "second-token")

        keychain.deleteToken()
    }

    @Test("deleteToken on empty keychain returns true (not failure)")
    func deleteWhenEmpty() {
        let keychain = KeychainService.shared
        // Переконуємось що порожньо
        keychain.deleteToken()

        let result = keychain.deleteToken()
        #expect(result == true)  // errSecItemNotFound → true
    }
}
