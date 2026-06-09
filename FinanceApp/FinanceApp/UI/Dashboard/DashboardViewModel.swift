// DashboardViewModel.swift
// ViewModel для екрану дашборду: агрегує витрати/доходи, готує дані для графіка.

import Foundation
import SwiftUI
import SwiftData

/// Вибраний період дашборду.
enum DashboardPeriod: String, CaseIterable, Identifiable {
    case currentMonth = "dashboard.period_current_month"
    case last30Days   = "dashboard.period_30_days"
    case week         = "dashboard.period_week"

    var id: String { rawValue }

    var titleKey: LocalizedStringKey { LocalizedStringKey(rawValue) }

    /// Обчислює початок та кінець вибраного периоду.
    func dateRange() -> (from: Date, to: Date) {
        let calendar = Calendar.current
        let now = Date()

        switch self {
        case .currentMonth:
            let components = calendar.dateComponents([.year, .month], from: now)
            let start = calendar.date(from: components) ?? now
            return (from: start, to: now)

        case .last30Days:
            let start = calendar.date(byAdding: .day, value: -30, to: now) ?? now
            return (from: start, to: now)

        case .week:
            let start = calendar.date(byAdding: .day, value: -7, to: now) ?? now
            return (from: start, to: now)
        }
    }
}

/// Дані одного сегмента донат-графіка.
struct CategoryChartData: Identifiable {
    let id: String
    let category: SpendingCategory
    let total: Decimal  // абсолютне значення (завжди > 0)
    let percentage: Double

    init(category: SpendingCategory, total: Decimal, percentage: Double) {
        self.id = category.rawValue
        self.category = category
        self.total = total
        self.percentage = percentage
    }
}

/// ViewModel для DashboardView.
@Observable
@MainActor
final class DashboardViewModel {

    // MARK: - Стан

    var selectedPeriod: DashboardPeriod = .currentMonth
    var chartData: [CategoryChartData] = []
    var totalExpenses: Decimal = 0
    var totalIncome: Decimal = 0
    var isLoading: Bool = false
    var errorMessage: String? = nil

    // MARK: - UAH-only код

    private static let uahCurrencyCode = 980

    // MARK: - Залежності

    private let repository: any TransactionRepositoryProtocol

    // MARK: - Ініціалізатор

    init(repository: any TransactionRepositoryProtocol) {
        self.repository = repository
    }

    // MARK: - Публічний API

    /// Завантажує та агрегує транзакції за поточний вибраний період.
    func loadData() async {
        isLoading = true
        errorMessage = nil

        do {
            let allTransactions = try await repository.fetchTransactions()
            let (from, to) = selectedPeriod.dateRange()

            // Фільтруємо за периодом + тільки UAH (agрегуємо по основній валюті)
            let periodTransactions = allTransactions.filter { tx in
                tx.date >= from && tx.date <= to && tx.currencyCode == Self.uahCurrencyCode
            }

            aggregate(transactions: periodTransactions)
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    // MARK: - Агрегація

    private func aggregate(transactions: [Transaction]) {
        var expensesByCategory: [SpendingCategory: Decimal] = [:]
        var incomeTotal: Decimal = 0
        var expenseTotal: Decimal = 0

        for tx in transactions {
            if tx.isExpense {
                let abs = -tx.amount // робимо позитивним
                expensesByCategory[tx.category, default: 0] += abs
                expenseTotal += abs
            } else {
                incomeTotal += tx.amount
            }
        }

        totalExpenses = expenseTotal
        totalIncome = incomeTotal

        // Будуємо дані для графіка (тільки витрати, без категорій income/transfers)
        if expenseTotal > 0 {
            chartData = expensesByCategory
                .filter { $0.key != .income }  // дохід — окрема секція
                .sorted { $0.value > $1.value }
                .map { category, total in
                    let percentage = (NSDecimalNumber(decimal: total).doubleValue /
                                     NSDecimalNumber(decimal: expenseTotal).doubleValue) * 100
                    return CategoryChartData(
                        category: category,
                        total: total,
                        percentage: percentage
                    )
                }
        } else {
            chartData = []
        }
    }
}
