// MockTransactionRepository.swift
// Мок-репозиторій з детермінованими даними для Preview та розробки без мережі.
// Усі дані фіксовані — результати стабільні між запусками.

import Foundation

/// Мок-реалізація репозиторію з тестовими даними.
@MainActor
final class MockTransactionRepository: TransactionRepositoryProtocol {

    // MARK: - Тестові рахунки

    static let mockAccounts: [BankAccount] = {
        let black = BankAccount(
            id: "mock-account-black-uah",
            maskedPan: "4441 **** **** 0001",
            type: "black",
            currencyCode: 980,          // UAH
            balanceMinor: 1_250_00,     // 1 250.00 ₴
            creditLimitMinor: 0
        )
        let white = BankAccount(
            id: "mock-account-white-usd",
            maskedPan: "5375 **** **** 0002",
            type: "white",
            currencyCode: 840,          // USD
            balanceMinor: 32_50,        // 32.50 $
            creditLimitMinor: 0
        )
        return [black, white]
    }()

    // MARK: - Тестові транзакції

    static let mockTransactions: [Transaction] = {
        let account = mockAccounts[0]
        var list: [Transaction] = []

        // Відносні дати для стабільності (від фіксованої точки)
        let base = Calendar.current.date(
            from: DateComponents(year: 2026, month: 6, day: 9, hour: 12)
        )!

        func date(daysAgo: Int, hour: Int = 12) -> Date {
            Calendar.current.date(
                byAdding: .day, value: -daysAgo,
                to: Calendar.current.date(bySetting: .hour, value: hour, of: base)!
            )!
        }

        // Сьогодні
        list.append(Transaction(
            id: "mock-tx-001",
            date: date(daysAgo: 0, hour: 9),
            amountMinor: -15_50,        // -15.50 ₴
            currencyCode: 980,
            mcc: 5411,
            descriptionText: "SILPO",
            balanceMinor: 1_250_00,
            categoryRaw: SpendingCategory.groceries.rawValue,
            account: account
        ))
        list.append(Transaction(
            id: "mock-tx-002",
            date: date(daysAgo: 0, hour: 11),
            amountMinor: -89_00,        // -89.00 ₴
            currencyCode: 980,
            mcc: 5812,
            descriptionText: "VETERANO PIZZA",
            balanceMinor: 1_265_50,
            categoryRaw: SpendingCategory.cafe.rawValue,
            account: account
        ))

        // Вчора
        list.append(Transaction(
            id: "mock-tx-003",
            date: date(daysAgo: 1, hour: 8),
            amountMinor: -42_00,        // -42.00 ₴
            currencyCode: 980,
            mcc: 4111,
            descriptionText: "КИЇВ МЕТРО",
            balanceMinor: 1_354_50,
            categoryRaw: SpendingCategory.transport.rawValue,
            account: account
        ))
        list.append(Transaction(
            id: "mock-tx-004",
            date: date(daysAgo: 1, hour: 15),
            amountMinor: -350_00,       // -350.00 ₴
            currencyCode: 980,
            mcc: 5912,
            descriptionText: "АНЦ АПТЕКА",
            balanceMinor: 1_396_50,
            categoryRaw: SpendingCategory.health.rawValue,
            account: account
        ))

        // 3 дні тому — зарплата
        list.append(Transaction(
            id: "mock-tx-005",
            date: date(daysAgo: 3, hour: 10),
            amountMinor: 25_000_00,     // +25 000.00 ₴
            currencyCode: 980,
            mcc: 0,
            descriptionText: "Переказ від ТОВ «Компанія»",
            balanceMinor: 1_746_50,
            categoryRaw: SpendingCategory.income.rawValue,
            account: account
        ))

        // 5 днів тому
        list.append(Transaction(
            id: "mock-tx-006",
            date: date(daysAgo: 5, hour: 19),
            amountMinor: -1_200_00,     // -1 200.00 ₴
            currencyCode: 980,
            mcc: 7832,
            descriptionText: "MULTIPLEX CINEMA",
            balanceMinor: 26_746_50,
            categoryRaw: SpendingCategory.entertainment.rawValue,
            account: account
        ))
        list.append(Transaction(
            id: "mock-tx-007",
            date: date(daysAgo: 5, hour: 14),
            amountMinor: -2_560_00,     // -2 560.00 ₴
            currencyCode: 980,
            mcc: 5651,
            descriptionText: "H&M KYIV",
            balanceMinor: 27_946_50,
            categoryRaw: SpendingCategory.shopping.rawValue,
            account: account
        ))

        // 7 днів тому — комунальні
        list.append(Transaction(
            id: "mock-tx-008",
            date: date(daysAgo: 7, hour: 9),
            amountMinor: -1_850_00,     // -1 850.00 ₴
            currencyCode: 980,
            mcc: 4900,
            descriptionText: "КИЇВЕНЕРГО",
            balanceMinor: 30_506_50,
            categoryRaw: SpendingCategory.utilities.rawValue,
            account: account
        ))

        // Переказ
        list.append(Transaction(
            id: "mock-tx-009",
            date: date(daysAgo: 2, hour: 13),
            amountMinor: -5_000_00,     // -5 000.00 ₴
            currencyCode: 980,
            mcc: 4829,
            descriptionText: "Переказ Андрію",
            balanceMinor: 32_356_50,
            categoryRaw: SpendingCategory.transfers.rawValue,
            account: account
        ))

        // Продукти — ще одна для різноманітності
        list.append(Transaction(
            id: "mock-tx-010",
            date: date(daysAgo: 4, hour: 18),
            amountMinor: -378_00,       // -378.00 ₴
            currencyCode: 980,
            mcc: 5411,
            descriptionText: "METRO C&C",
            balanceMinor: 37_356_50,
            categoryRaw: SpendingCategory.groceries.rawValue,
            account: account
        ))

        // Сортуємо за датою (найновіші перші) для стабільності
        return list.sorted { $0.date > $1.date }
    }()

    // MARK: - TransactionRepositoryProtocol

    func fetchTransactions() async throws -> [Transaction] {
        Self.mockTransactions
    }

    func fetchTransactions(for account: BankAccount) async throws -> [Transaction] {
        Self.mockTransactions.filter { $0.account?.id == account.id }
    }

    func upsert(transactions: [Transaction]) async throws {
        // У мок-репозиторії запис не підтримується — ігноруємо
    }

    func delete(transactionID: String) async throws {
        // У мок-репозиторії видалення не підтримується — ігноруємо
    }

    func fetchAccounts() async throws -> [BankAccount] {
        Self.mockAccounts
    }

    func upsert(accounts: [BankAccount]) async throws {
        // У мок-репозиторії запис не підтримується — ігноруємо
    }
}
