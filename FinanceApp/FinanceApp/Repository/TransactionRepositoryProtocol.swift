// TransactionRepositoryProtocol.swift
// Протокол репозиторію транзакцій.
// Дозволяє підміняти реальну SwiftData-реалізацію на мок у тестах/Preview.

import Foundation

/// Абстракція доступу до транзакцій і рахунків.
/// `@MainActor`, бо SwiftData-моделі не є `Sendable` і прив'язані до головного контексту.
@MainActor
protocol TransactionRepositoryProtocol {

    // MARK: - Транзакції

    /// Повертає всі транзакції, відсортовані за датою (найновіші перші).
    func fetchTransactions() async throws -> [Transaction]

    /// Повертає транзакції для конкретного рахунку.
    func fetchTransactions(for account: BankAccount) async throws -> [Transaction]

    /// Апсертує транзакції (insert або update) з дедублікацією за id.
    /// Якщо транзакція вже існує і categoryOverridden == true — категорія не перезаписується.
    func upsert(transactions: [Transaction]) async throws

    /// Видаляє транзакцію за id.
    func delete(transactionID: String) async throws

    // MARK: - Рахунки

    /// Повертає всі банківські рахунки.
    func fetchAccounts() async throws -> [BankAccount]

    /// Апсертує рахунки (insert або update) за id.
    func upsert(accounts: [BankAccount]) async throws
}
