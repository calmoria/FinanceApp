// MonobankErrorLocalizer.swift
// Перетворює MonobankError на локалізований рядок для відображення у UI.
// errorDescription повертає лише ключі — реальна локалізація відбувається тут.

import Foundation

/// Перетворює MonobankError або будь-яку Error на локалізований рядок.
enum MonobankErrorLocalizer {

    /// Повертає локалізований опис помилки для відображення користувачеві.
    static func localizedMessage(for error: Error) -> String {
        if let monoError = error as? MonobankError {
            return localizedMessage(for: monoError)
        }
        // Невідома помилка — загальний фолбек
        return String(localized: "error.unknown")
    }

    /// Повертає локалізований опис MonobankError.
    static func localizedMessage(for error: MonobankError) -> String {
        switch error {
        case .invalidToken, .unauthorized:
            return String(localized: "error.invalid_token")

        case .rateLimited:
            return String(localized: "error.rate_limited")

        case .periodTooLong:
            return String(localized: "error.period_too_long")

        case .network:
            return String(localized: "error.network")

        case .decoding:
            return String(localized: "error.decoding")

        case .http(let statusCode):
            // Форматуємо з кодом статусу
            return String(
                format: String(localized: "error.http_generic"),
                String(statusCode)
            )
        }
    }
}
