// MonobankAPIClient.swift
// HTTP-клієнт для Monobank API.
//
// Вибір actor vs @MainActor:
//   Використовуємо actor (не @MainActor) — мережеві запити не потребують
//   головного потоку і не взаємодіють зі SwiftData напряму.
//   MonobankSyncService (@MainActor) викликає методи через await і
//   переносить результати (DTO, Sendable) у свій контекст.
//
// Троттлінг statement:
//   Actor зберігає lastStatementRequestDate. Якщо від останнього запиту
//   минуло менше 60 секунд — кидає .rateLimited(retryAfter:) замість очікування.
//   MonobankSyncService вирішує чи ретраїти з backoff.
//
// Ретрай на 429:
//   Вбудований механізм — до maxRetries спроб з експоненціальним backoff.
//   Поважає Retry-After з заголовка якщо сервер повертає.

import Foundation

/// Actor-клієнт для Monobank Personal API.
actor MonobankAPIClient {

    // MARK: - Константи

    private enum API {
        static let baseURL = URL(string: "https://api.monobank.ua")!
        static let tokenHeader = "X-Token"
        /// Мінімальний інтервал між statement-запитами (секунди)
        static let statementThrottleInterval: TimeInterval = 60
        /// Максимальна тривалість одного statement-запиту (31 день у секундах)
        static let maxStatementPeriod: TimeInterval = 2_682_000
        /// Кількість ретраїв на 429
        static let maxRetries = 3
        /// Початкова затримка backoff (секунди)
        static let backoffBase: TimeInterval = 5
    }

    // MARK: - Стан

    private let session: URLSession
    private let decoder: JSONDecoder
    /// Час останнього statement-запиту (для троттлінгу)
    private var lastStatementRequestDate: Date?

    // MARK: - Ініціалізатор

    init(session: URLSession = .shared) {
        self.session = session
        self.decoder = JSONDecoder()
    }

    // MARK: - Публічний API

    /// Отримує інформацію про клієнта та список рахунків.
    /// - Parameter token: персональний токен Monobank
    func fetchClientInfo(token: String) async throws -> MonobankClientInfoDTO {
        let url = API.baseURL.appendingPathComponent("/personal/client-info")
        let request = buildRequest(url: url, token: token)
        return try await perform(request: request)
    }

    /// Отримує виписку по рахунку за вказаний період.
    /// - Parameters:
    ///   - token: персональний токен Monobank
    ///   - account: id рахунку або "0" для дефолтного
    ///   - from: початок періоду (Date)
    ///   - to: кінець періоду (Date)
    /// - Throws: MonobankError.periodTooLong якщо to-from > 31 дня
    /// - Throws: MonobankError.rateLimited якщо запит надто ранній
    func fetchStatement(
        token: String,
        account: String,
        from: Date,
        to: Date
    ) async throws -> [MonobankStatementItemDTO] {
        // Перевірка тривалості ПЕРЕД будь-яким запитом
        let interval = to.timeIntervalSince(from)
        guard interval > 0, interval <= API.maxStatementPeriod else {
            throw MonobankError.periodTooLong
        }

        // Перевірка троттлінгу
        if let last = lastStatementRequestDate {
            let elapsed = Date().timeIntervalSince(last)
            if elapsed < API.statementThrottleInterval {
                let remaining = API.statementThrottleInterval - elapsed
                throw MonobankError.rateLimited(retryAfter: remaining)
            }
        }

        let fromUnix = Int(from.timeIntervalSince1970)
        let toUnix   = Int(to.timeIntervalSince1970)
        let path = "/personal/statement/\(account)/\(fromUnix)/\(toUnix)"
        let url = API.baseURL.appendingPathComponent(path)
        let request = buildRequest(url: url, token: token)

        // Виконуємо з ретраями на 429
        let result: [MonobankStatementItemDTO] = try await performWithRetry(request: request)
        lastStatementRequestDate = Date()
        return result
    }

    // MARK: - Приватні методи

    private func buildRequest(url: URL, token: String) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(token, forHTTPHeaderField: API.tokenHeader)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }

    /// Виконує запит без ретраїв. Декодує відповідь у вказаний тип.
    private func perform<T: Decodable>(request: URLRequest) async throws -> T {
        let (data, response) = try await fetchData(request: request)
        return try decode(T.self, from: data, response: response)
    }

    /// Виконує запит з ретраями на 429 (exponential backoff).
    private func performWithRetry<T: Decodable>(request: URLRequest) async throws -> T {
        var attempt = 0
        while true {
            do {
                let (data, response) = try await fetchData(request: request)
                return try decode(T.self, from: data, response: response)
            } catch MonobankError.rateLimited(let retryAfter) {
                attempt += 1
                guard attempt <= API.maxRetries else {
                    throw MonobankError.rateLimited(retryAfter: retryAfter)
                }
                // Якщо сервер передав Retry-After — поважаємо, інакше exponential backoff
                let delay = retryAfter ?? (API.backoffBase * pow(2.0, Double(attempt - 1)))
                // Обмежуємо максимальну затримку 60 секундами
                let cappedDelay = min(delay, 60)
                try await Task.sleep(nanoseconds: UInt64(cappedDelay * 1_000_000_000))
            }
            // Інші помилки — не ретраїмо, кидаємо вгору
        }
    }

    /// Виконує URLSession запит і повертає сирі дані + відповідь.
    private func fetchData(request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        do {
            let (data, response) = try await session.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw MonobankError.network(underlying: URLError(.badServerResponse))
            }
            return (data, httpResponse)
        } catch let error as MonobankError {
            throw error
        } catch {
            throw MonobankError.network(underlying: error)
        }
    }

    /// Декодує відповідь або кидає типізовану помилку.
    private func decode<T: Decodable>(
        _ type: T.Type,
        from data: Data,
        response: HTTPURLResponse
    ) throws -> T {
        switch response.statusCode {
        case 200..<300:
            do {
                return try decoder.decode(type, from: data)
            } catch {
                throw MonobankError.decoding(underlying: error)
            }
        case 403:
            throw MonobankError.unauthorized
        case 429:
            // Зчитуємо Retry-After якщо є
            let retryAfter: TimeInterval?
            if let value = response.value(forHTTPHeaderField: "Retry-After"),
               let seconds = TimeInterval(value) {
                retryAfter = seconds
            } else {
                retryAfter = nil
            }
            throw MonobankError.rateLimited(retryAfter: retryAfter)
        default:
            throw MonobankError.http(statusCode: response.statusCode)
        }
    }
}
