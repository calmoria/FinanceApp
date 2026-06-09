// MonobankError.swift
// Типізовані помилки Monobank API.
// Використовується у MonobankAPIClient та MonobankSyncService.

import Foundation

/// Помилки при роботі з Monobank API.
enum MonobankError: Error, LocalizedError, Sendable {

    /// Токен відсутній або недійсний (HTTP 403 або токен не знайдено у Keychain)
    case invalidToken

    /// HTTP 403 — unauthorized (завжди означає недійсний токен)
    case unauthorized

    /// HTTP 429 — занадто багато запитів.
    /// retryAfter — кількість секунд до наступної спроби (якщо передав сервер)
    case rateLimited(retryAfter: TimeInterval?)

    /// Запитуваний період перевищує 31 день (2_682_000 секунд)
    case periodTooLong

    /// Мережева помилка (URLError тощо)
    case network(underlying: Error)

    /// Помилка декодування відповіді
    case decoding(underlying: Error)

    /// Інша HTTP-помилка зі статус-кодом
    case http(statusCode: Int)

    // MARK: - LocalizedError

    var errorDescription: String? {
        switch self {
        case .invalidToken, .unauthorized:
            return "invalid_token_error"
        case .rateLimited:
            return "rate_limited_error"
        case .periodTooLong:
            return "period_too_long_error"
        case .network:
            return "network_error"
        case .decoding:
            return "decoding_error"
        case .http(let code):
            return "http_error_\(code)"
        }
    }
}
