// MoneyFormatter.swift
// Форматування грошових сум: Decimal + ISO 4217 числовий код → рядок валюти.
// Використовує Decimal (не Double) для точності.

import Foundation

/// Утиліта форматування грошових сум.
enum MoneyFormatter {

    // MARK: - Таблиця числових кодів ISO 4217 → буквений код

    private static let currencyCodeMap: [Int: String] = [
        980: "UAH",
        840: "USD",
        978: "EUR",
        826: "GBP",
        756: "CHF",
        203: "CZK",
        985: "PLN",
        348: "HUF",
        642: "RON",
        208: "DKK",
        752: "SEK",
        578: "NOK",
        975: "BGN",
        191: "HRK",
        941: "RSD",
        946: "RON",
        949: "TRY",
        784: "AED",
        376: "ILS",
        036: "AUD",
        124: "CAD",
        392: "JPY",
        156: "CNY",
    ]

    // MARK: - Публічний API

    /// Форматує суму у рядок валюти.
    /// - Parameters:
    ///   - amount: сума (Decimal)
    ///   - currencyCode: числовий ISO 4217 код валюти
    ///   - locale: локаль для форматування (default — uk_UA)
    /// - Returns: відформатований рядок, наприклад «-89,00 ₴» або «32,50 $»
    static func format(
        _ amount: Decimal,
        currencyCode: Int,
        locale: Locale = Locale(identifier: "uk_UA")
    ) -> String {
        let isoCode = currencyCodeMap[currencyCode] ?? "UAH"

        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = isoCode
        formatter.locale = locale
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2

        // Конвертуємо Decimal через NSDecimalNumber для NumberFormatter
        let nsAmount = amount as NSDecimalNumber
        return formatter.string(from: nsAmount) ?? "\(amount) \(isoCode)"
    }

    /// Повертає буквений ISO 4217 код для числового коду.
    static func isoCode(for numericCode: Int) -> String {
        currencyCodeMap[numericCode] ?? "UAH"
    }
}
