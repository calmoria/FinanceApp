// MonobankSyncService.swift
// Оркестратор синхронізації з Monobank API.
//
// @MainActor — оскільки взаємодіє з TransactionRepositoryProtocol (@MainActor)
// та доменними моделями SwiftData (non-Sendable).
//
// Стратегія statement-запитів:
//   Якщо запитуваний період > 31 дня — автоматично ділимо на чанки ≤31 дня
//   і виконуємо послідовно. Між чанками чекаємо 60 секунд (ліміт API).
//   Це дозволяє imпортувати довгу початкову виписку (до 6 місяців і більше)
//   без ручного поділу на боці UI.
//
// Результат синхронізації повертається як SyncResult.
// UI (Етап 4) просто викликає sync(from:to:) та обробляє SyncResult/MonobankError.

import Foundation

// MARK: - Результат синхронізації

/// Результат виконання синхронізації.
struct SyncResult: Sendable {
    /// Кількість оброблених рахунків
    let accountsUpserted: Int
    /// Кількість оброблених транзакцій
    let transactionsUpserted: Int
    /// Попередження (наприклад, hold-операції)
    let warnings: [String]
}

// MARK: - MonobankSyncService

/// Оркестратор синхронізації даних Monobank у локальне сховище.
@MainActor
final class MonobankSyncService {

    // MARK: - Залежності

    private let apiClient: MonobankAPIClient
    private let keychain: KeychainService
    private let repository: any TransactionRepositoryProtocol

    // MARK: - Константи

    private enum Config {
        /// Максимальна тривалість одного statement-чанку (31 день у секундах)
        static let maxChunkInterval: TimeInterval = 2_682_000
        /// Затримка між чанками (секунди) — поважаємо ліміт 1 запит/60 с
        static let interChunkDelay: TimeInterval = 61
    }

    // MARK: - Ініціалізатор

    init(
        apiClient: MonobankAPIClient = MonobankAPIClient(),
        keychain: KeychainService = .shared,
        repository: any TransactionRepositoryProtocol
    ) {
        self.apiClient = apiClient
        self.keychain = keychain
        self.repository = repository
    }

    // MARK: - Публічний API

    /// Виконує повну синхронізацію: рахунки + виписка за вказаний період.
    ///
    /// Алгоритм:
    /// 1. Зчитує токен з Keychain → помилка invalidToken якщо відсутній
    /// 2. fetchClientInfo → upsert рахунків у репозиторій
    /// 3. Для кожного рахунку: ділить [from, to] на чанки ≤31 дня
    ///    і послідовно виконує fetchStatement + upsert
    /// 4. Між чанками очікує 61 секунду
    ///
    /// - Parameters:
    ///   - from: початок запитуваного періоду
    ///   - to: кінець запитуваного периоду (default = зараз)
    /// - Returns: SyncResult з кількістю оброблених записів
    /// - Throws: MonobankError
    func sync(from: Date, to: Date = Date()) async throws -> SyncResult {
        // Крок 1 — токен
        guard let token = keychain.readToken() else {
            throw MonobankError.invalidToken
        }

        var warnings: [String] = []

        // Крок 2 — інформація про клієнта та рахунки
        let clientInfo = try await apiClient.fetchClientInfo(token: token)
        let accounts = clientInfo.accounts.map { MonobankNormalizer.bankAccount(from: $0) }
        try await repository.upsert(accounts: accounts)

        // Крок 3 — виписка по кожному рахунку
        var totalTransactions = 0
        let savedAccounts = try await repository.fetchAccounts()

        for accountDTO in clientInfo.accounts {
            // Знаходимо відповідний збережений об'єкт BankAccount для зв'язку
            let savedAccount = savedAccounts.first(where: { $0.id == accountDTO.id })

            let chunks = makeChunks(from: from, to: to)

            for (index, chunk) in chunks.enumerated() {
                // Між чанками очікуємо щоб не перевищити ліміт API
                if index > 0 {
                    try await Task.sleep(nanoseconds: UInt64(Config.interChunkDelay * 1_000_000_000))
                }

                let items = try await apiClient.fetchStatement(
                    token: token,
                    account: accountDTO.id,
                    from: chunk.from,
                    to: chunk.to
                )

                // Попередження про hold-транзакції (вони можуть змінитись або скасуватись)
                let holdCount = items.filter { $0.hold }.count
                if holdCount > 0 {
                    warnings.append("hold_transactions_warning:\(accountDTO.id):\(holdCount)")
                }

                let transactions = items.map {
                    MonobankNormalizer.transaction(from: $0, account: savedAccount)
                }
                try await repository.upsert(transactions: transactions)
                totalTransactions += transactions.count
            }
        }

        return SyncResult(
            accountsUpserted: accounts.count,
            transactionsUpserted: totalTransactions,
            warnings: warnings
        )
    }

    /// Синхронізує лише виписку для одного рахунку за вказаний період.
    /// Зручно для поновлення конкретного рахунку з UI.
    ///
    /// - Parameters:
    ///   - accountID: id рахунку або "0" для дефолтного
    ///   - from: початок
    ///   - to: кінець (default = зараз)
    func syncAccount(accountID: String, from: Date, to: Date = Date()) async throws -> SyncResult {
        guard let token = keychain.readToken() else {
            throw MonobankError.invalidToken
        }

        let savedAccounts = try await repository.fetchAccounts()
        let savedAccount = savedAccounts.first(where: { $0.id == accountID })

        var warnings: [String] = []
        var totalTransactions = 0
        let chunks = makeChunks(from: from, to: to)

        for (index, chunk) in chunks.enumerated() {
            if index > 0 {
                try await Task.sleep(nanoseconds: UInt64(Config.interChunkDelay * 1_000_000_000))
            }

            let items = try await apiClient.fetchStatement(
                token: token,
                account: accountID,
                from: chunk.from,
                to: chunk.to
            )

            let holdCount = items.filter { $0.hold }.count
            if holdCount > 0 {
                warnings.append("hold_transactions_warning:\(accountID):\(holdCount)")
            }

            let transactions = items.map {
                MonobankNormalizer.transaction(from: $0, account: savedAccount)
            }
            try await repository.upsert(transactions: transactions)
            totalTransactions += transactions.count
        }

        return SyncResult(
            accountsUpserted: 0,
            transactionsUpserted: totalTransactions,
            warnings: warnings
        )
    }

    // MARK: - Приватні методи

    /// Розбиває період [from, to] на чанки не більше 31 дня.
    private func makeChunks(from: Date, to: Date) -> [(from: Date, to: Date)] {
        var chunks: [(from: Date, to: Date)] = []
        var chunkStart = from

        while chunkStart < to {
            let chunkEnd = min(
                chunkStart.addingTimeInterval(Config.maxChunkInterval),
                to
            )
            chunks.append((from: chunkStart, to: chunkEnd))
            chunkStart = chunkEnd
        }

        // Гарантія: якщо from == to — повертаємо порожній масив
        return chunks
    }
}
