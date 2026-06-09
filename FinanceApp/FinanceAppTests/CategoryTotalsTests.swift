// CategoryTotalsTests.swift
// «Сума категорій = загальний розхід» — перевірка математики агрегації.
// Усі суми Decimal, без втрати копійок.

import Testing
import Foundation
@testable import FinanceApp

// MARK: - Aggregation helper (mirrors DashboardViewModel.aggregate)

/// Повторює логіку агрегації з DashboardViewModel, але як pure function — без @Observable.
private func aggregate(
    transactions: [Transaction]
) -> (expenseTotal: Decimal, byCategory: [SpendingCategory: Decimal]) {
    var expensesByCategory: [SpendingCategory: Decimal] = [:]
    var expenseTotal: Decimal = 0

    for tx in transactions where tx.isExpense {
        let abs = -(tx.amount) // tx.amount від'ємне → робимо позитивним
        expensesByCategory[tx.category, default: 0] += abs
        expenseTotal += abs
    }

    return (expenseTotal, expensesByCategory)
}

// MARK: - Fixture: deterministic set of UAH expense transactions

private func makeExpenseTx(id: String, amountMinor: Int, category: SpendingCategory) -> Transaction {
    precondition(amountMinor < 0, "Expense must be negative")
    return Transaction(
        id: id,
        date: Date(timeIntervalSince1970: 1_717_776_000),
        amountMinor: amountMinor,
        currencyCode: 980,
        mcc: 5411,
        descriptionText: "Test",
        balanceMinor: 0,
        categoryRaw: category.rawValue
    )
}

// MARK: - Tests

@Suite("Category totals sum integrity")
struct CategoryTotalsTests {

    @Test("Sum of category totals equals overall expense total")
    func sumOfCategoriesEqualsTotal() {
        let transactions: [Transaction] = [
            makeExpenseTx(id: "t1", amountMinor: -1550,   category: .groceries),    // -15.50
            makeExpenseTx(id: "t2", amountMinor: -8900,   category: .cafe),         // -89.00
            makeExpenseTx(id: "t3", amountMinor: -4200,   category: .transport),    // -42.00
            makeExpenseTx(id: "t4", amountMinor: -35000,  category: .health),       // -350.00
            makeExpenseTx(id: "t5", amountMinor: -120000, category: .entertainment),// -1200.00
            makeExpenseTx(id: "t6", amountMinor: -256000, category: .shopping),     // -2560.00
            makeExpenseTx(id: "t7", amountMinor: -185000, category: .utilities),    // -1850.00
            makeExpenseTx(id: "t8", amountMinor: -500000, category: .transfers),    // -5000.00
            makeExpenseTx(id: "t9", amountMinor: -37800,  category: .groceries),    // -378.00
        ]

        let (total, byCategory) = aggregate(transactions: transactions)

        // Сума по категоріях повинна точно дорівнювати загальній
        let categorySum = byCategory.values.reduce(Decimal(0), +)
        #expect(categorySum == total, "Category sum \(categorySum) ≠ total \(total)")
    }

    @Test("No penny lost: odd amounts add up exactly")
    func noPennyLost() {
        // 1 коп + 1 коп + 1 коп = 3 коп
        let txs: [Transaction] = [
            makeExpenseTx(id: "p1", amountMinor: -1, category: .groceries),
            makeExpenseTx(id: "p2", amountMinor: -1, category: .groceries),
            makeExpenseTx(id: "p3", amountMinor: -1, category: .groceries),
        ]
        let (total, byCategory) = aggregate(transactions: txs)
        #expect(total == Decimal(string: "0.03")!)
        #expect(byCategory[.groceries] == Decimal(string: "0.03")!)
    }

    @Test("Income transactions are NOT included in expense total")
    func incomeTxExcluded() {
        let expense = makeExpenseTx(id: "e1", amountMinor: -10000, category: .groceries)
        let income = Transaction(
            id: "i1",
            date: Date(timeIntervalSince1970: 0),
            amountMinor: 50000,    // позитивне → income
            currencyCode: 980,
            mcc: 0,
            descriptionText: "Salary",
            balanceMinor: 0,
            categoryRaw: SpendingCategory.income.rawValue
        )
        let (total, byCategory) = aggregate(transactions: [expense, income])

        #expect(total == Decimal(string: "100.00")!)
        #expect(byCategory[.income] == nil)
    }

    @Test("Zero-amount transactions do not inflate total")
    func zeroAmountNotInflating() {
        let expense = makeExpenseTx(id: "e1", amountMinor: -1000, category: .transport)
        let zeroTx = Transaction(
            id: "z1",
            date: Date(timeIntervalSince1970: 0),
            amountMinor: 0,
            currencyCode: 980,
            mcc: 0,
            descriptionText: "Technical",
            balanceMinor: 0,
            categoryRaw: SpendingCategory.other.rawValue
        )
        let (total, _) = aggregate(transactions: [expense, zeroTx])
        #expect(total == Decimal(string: "10.00")!)
    }

    @Test("Large amounts: 10 * 25000.00 UAH — no floating point drift")
    func largeAmountsNoFloatDrift() {
        // 10 транзакцій по -25_000_00 копійок (-25000.00 грн кожна)
        let txs = (1...10).map { i in
            makeExpenseTx(id: "big-\(i)", amountMinor: -2_500_000, category: .shopping)
        }
        let (total, byCategory) = aggregate(transactions: txs)

        #expect(total == Decimal(string: "250000.00")!)
        #expect(byCategory[.shopping] == Decimal(string: "250000.00")!)
    }

    @Test("Multiple categories: each category total is correct")
    func perCategoryTotalAccuracy() {
        let txs: [Transaction] = [
            makeExpenseTx(id: "g1", amountMinor: -100, category: .groceries),
            makeExpenseTx(id: "g2", amountMinor: -200, category: .groceries),
            makeExpenseTx(id: "c1", amountMinor: -333, category: .cafe),
        ]
        let (total, byCategory) = aggregate(transactions: txs)

        #expect(byCategory[.groceries] == Decimal(string: "3.00")!)
        #expect(byCategory[.cafe]      == Decimal(string: "3.33")!)
        #expect(total                   == Decimal(string: "6.33")!)

        // Сума категорій = загальна
        let catSum = byCategory.values.reduce(Decimal(0), +)
        #expect(catSum == total)
    }

    @Test("Empty transaction list → zero total and empty categories")
    func emptyTransactions() {
        let (total, byCategory) = aggregate(transactions: [])
        #expect(total == Decimal(0))
        #expect(byCategory.isEmpty)
    }

    @Test("Non-UAH transactions excluded via currencyCode filter")
    func nonUAHFiltered() {
        // DashboardViewModel фільтрує лише UAH (980); тут перевіряємо логіку вручну
        let uah = makeExpenseTx(id: "uah1", amountMinor: -1000, category: .groceries)
        let usd = Transaction(
            id: "usd1",
            date: Date(timeIntervalSince1970: 0),
            amountMinor: -5000,  // USD
            currencyCode: 840,
            mcc: 5812,
            descriptionText: "USD purchase",
            balanceMinor: 0,
            categoryRaw: SpendingCategory.cafe.rawValue
        )

        // Фільтруємо як DashboardViewModel: тільки UAH
        let uahOnly = [uah, usd].filter { $0.currencyCode == 980 }
        let (total, byCategory) = aggregate(transactions: uahOnly)

        #expect(total == Decimal(string: "10.00")!)
        #expect(byCategory[.cafe] == nil)  // USD cafe не потрапила
    }
}
