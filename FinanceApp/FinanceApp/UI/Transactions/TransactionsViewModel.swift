// TransactionsViewModel.swift
// ViewModel для екрану списку транзакцій.
// Відповідає за завантаження, оновлення, групування та синхронізацію.

import Foundation
import SwiftData

/// Стан завантаження транзакцій.
enum LoadingState {
    case idle
    case loading
    case loaded
    case error(String)
}

/// ViewModel для TransactionsView.
@Observable
@MainActor
final class TransactionsViewModel {

    // MARK: - Публічний стан

    /// Поточний стан завантаження
    var loadingState: LoadingState = .idle

    /// Транзакції, згруповані по датах (ключ — початок доби)
    var groupedTransactions: [(date: Date, transactions: [Transaction])] = []

    /// Повідомлення про hold-транзакції (якщо є)
    var holdWarnings: [String] = []

    /// Помилка синхронізації (якщо є)
    var syncError: String? = nil

    /// Чи відбувається синхронізація зараз
    var isSyncing: Bool = false

    // MARK: - Приватні залежності

    private let repository: any TransactionRepositoryProtocol
    private let syncService: MonobankSyncService

    // MARK: - Ініціалізатор

    init(
        repository: any TransactionRepositoryProtocol,
        syncService: MonobankSyncService
    ) {
        self.repository = repository
        self.syncService = syncService
    }

    // MARK: - Завантаження

    /// Завантажує транзакції з локального сховища.
    func loadTransactions() async {
        guard case .idle = loadingState else { return }
        loadingState = .loading

        do {
            let transactions = try await repository.fetchTransactions()
            groupedTransactions = group(transactions: transactions)
            loadingState = .loaded
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }

    /// Перезавантажує транзакції (після синхронізації або при помилці).
    func reloadTransactions() async {
        do {
            let transactions = try await repository.fetchTransactions()
            groupedTransactions = group(transactions: transactions)
            loadingState = .loaded
        } catch {
            loadingState = .error(error.localizedDescription)
        }
    }

    // MARK: - Синхронізація

    /// Синхронізує транзакції з Monobank API за останні 30 днів.
    func sync() async {
        guard !isSyncing else { return }
        isSyncing = true
        syncError = nil
        holdWarnings = []

        let from = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()

        do {
            let result = try await syncService.sync(from: from)
            // Парсимо попередження про hold-транзакції
            holdWarnings = parseHoldWarnings(from: result.warnings)
            await reloadTransactions()
        } catch {
            syncError = MonobankErrorLocalizer.localizedMessage(for: error)
            // Все одно показуємо наявні локальні дані
            await reloadTransactions()
        }

        isSyncing = false
    }

    /// Закриває банер помилки синхронізації.
    func dismissSyncError() {
        syncError = nil
    }

    /// Закриває попередження про hold-транзакції.
    func dismissHoldWarnings() {
        holdWarnings = []
    }

    // MARK: - Групування

    /// Групує транзакції по початку доби (Calendar.current).
    private func group(
        transactions: [Transaction]
    ) -> [(date: Date, transactions: [Transaction])] {
        let calendar = Calendar.current
        var dict: [Date: [Transaction]] = [:]

        for transaction in transactions {
            let dayStart = calendar.startOfDay(for: transaction.date)
            dict[dayStart, default: []].append(transaction)
        }

        return dict
            .map { (date: $0.key, transactions: $0.value.sorted { $0.date > $1.date }) }
            .sorted { $0.date > $1.date }
    }

    // MARK: - Hold warnings

    /// Парсить рядки попереджень формату "hold_transactions_warning:<accountID>:<count>"
    private func parseHoldWarnings(from warnings: [String]) -> [String] {
        var result: [String] = []
        for warning in warnings {
            let parts = warning.split(separator: ":", maxSplits: 2)
            if parts.count == 3, parts[0] == "hold_transactions_warning",
               let count = Int(parts[2]) {
                let message = String(
                    format: String(localized: "transactions.hold_warning"),
                    count
                )
                result.append(message)
            }
        }
        return result
    }
}
