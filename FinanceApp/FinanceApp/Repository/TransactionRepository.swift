// TransactionRepository.swift
// Реалізація TransactionRepositoryProtocol на базі SwiftData ModelContext.
// Усі операції запису виконуються в MainActor контексті.

import Foundation
import SwiftData

/// Репозиторій транзакцій з реальним SwiftData-сховищем.
@MainActor
final class TransactionRepository: TransactionRepositoryProtocol {

    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    // MARK: - Транзакції

    func fetchTransactions() async throws -> [Transaction] {
        let descriptor = FetchDescriptor<Transaction>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        return try context.fetch(descriptor)
    }

    func fetchTransactions(for account: BankAccount) async throws -> [Transaction] {
        let accountID = account.id
        let descriptor = FetchDescriptor<Transaction>(
            predicate: #Predicate { $0.account?.id == accountID },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        return try context.fetch(descriptor)
    }

    func upsert(transactions: [Transaction]) async throws {
        for incoming in transactions {
            // Пошук існуючої транзакції за унікальним id
            let incomingID = incoming.id
            let descriptor = FetchDescriptor<Transaction>(
                predicate: #Predicate { $0.id == incomingID }
            )
            if let existing = try context.fetch(descriptor).first {
                // Оновлюємо поля, але НЕ перезаписуємо категорію якщо вона була змінена вручну
                existing.date = incoming.date
                existing.amountMinor = incoming.amountMinor
                existing.currencyCode = incoming.currencyCode
                existing.mcc = incoming.mcc
                existing.descriptionText = incoming.descriptionText
                existing.balanceMinor = incoming.balanceMinor
                existing.account = incoming.account

                if !existing.categoryOverridden {
                    existing.categoryRaw = incoming.categoryRaw
                }
                // categoryOverridden залишається незмінним
            } else {
                // Нова транзакція — просто вставляємо
                context.insert(incoming)
            }
        }
        try context.save()
    }

    func delete(transactionID: String) async throws {
        let descriptor = FetchDescriptor<Transaction>(
            predicate: #Predicate { $0.id == transactionID }
        )
        if let existing = try context.fetch(descriptor).first {
            context.delete(existing)
            try context.save()
        }
    }

    // MARK: - Рахунки

    func fetchAccounts() async throws -> [BankAccount] {
        let descriptor = FetchDescriptor<BankAccount>()
        return try context.fetch(descriptor)
    }

    func upsert(accounts: [BankAccount]) async throws {
        for incoming in accounts {
            let incomingID = incoming.id
            let descriptor = FetchDescriptor<BankAccount>(
                predicate: #Predicate { $0.id == incomingID }
            )
            if let existing = try context.fetch(descriptor).first {
                existing.maskedPan = incoming.maskedPan
                existing.type = incoming.type
                existing.currencyCode = incoming.currencyCode
                existing.balanceMinor = incoming.balanceMinor
                existing.creditLimitMinor = incoming.creditLimitMinor
            } else {
                context.insert(incoming)
            }
        }
        try context.save()
    }
}
