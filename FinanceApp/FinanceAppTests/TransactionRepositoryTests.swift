// TransactionRepositoryTests.swift
// Тести дедублікації (upsert) та видалення даних у TransactionRepository.
// Використовує in-memory ModelContainer — без дискового сховища, детерміновано.

import Testing
import Foundation
import SwiftData
@testable import FinanceApp

// MARK: - In-memory container helper

@MainActor
private func makeInMemoryContainer() throws -> ModelContainer {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    return try ModelContainer(
        for: Transaction.self, BankAccount.self,
        configurations: config
    )
}

// MARK: - Fixture builders

@MainActor
private func makeTx(
    id: String,
    amountMinor: Int = -1000,
    categoryRaw: String = SpendingCategory.groceries.rawValue,
    categoryOverridden: Bool = false
) -> Transaction {
    Transaction(
        id: id,
        date: Date(timeIntervalSince1970: 1_717_776_000),
        amountMinor: amountMinor,
        currencyCode: 980,
        mcc: 5411,
        descriptionText: "Test \(id)",
        balanceMinor: 100_000,
        categoryRaw: categoryRaw,
        categoryOverridden: categoryOverridden
    )
}

@MainActor
private func makeAccount(id: String, balanceMinor: Int = 100_000) -> BankAccount {
    BankAccount(
        id: id,
        maskedPan: "4441 **** **** 0001",
        type: "black",
        currencyCode: 980,
        balanceMinor: balanceMinor
    )
}

// MARK: - Upsert / deduplication tests

@Suite("TransactionRepository: upsert deduplication", .serialized)
@MainActor
struct TransactionRepositoryUpsertTests {

    @Test("Insert three unique transactions → fetch returns three")
    func insertThreeUnique() async throws {
        let container = try makeInMemoryContainer()
        let repo = TransactionRepository(context: container.mainContext)

        let txs = [makeTx(id: "t1"), makeTx(id: "t2"), makeTx(id: "t3")]
        try await repo.upsert(transactions: txs)

        let fetched = try await repo.fetchTransactions()
        #expect(fetched.count == 3)
    }

    @Test("Upsert same IDs twice → count stays at original count")
    func upsertSameIDsTwice() async throws {
        let container = try makeInMemoryContainer()
        let repo = TransactionRepository(context: container.mainContext)

        let txs = [makeTx(id: "t1"), makeTx(id: "t2")]
        try await repo.upsert(transactions: txs)

        // Другий upsert тих самих ID
        let txs2 = [makeTx(id: "t1"), makeTx(id: "t2")]
        try await repo.upsert(transactions: txs2)

        let fetched = try await repo.fetchTransactions()
        #expect(fetched.count == 2)
    }

    @Test("Upsert updates amountMinor of existing transaction")
    func upsertUpdatesAmount() async throws {
        let container = try makeInMemoryContainer()
        let repo = TransactionRepository(context: container.mainContext)

        let original = makeTx(id: "t1", amountMinor: -1000)
        try await repo.upsert(transactions: [original])

        let updated = makeTx(id: "t1", amountMinor: -2000)
        try await repo.upsert(transactions: [updated])

        let fetched = try await repo.fetchTransactions()
        #expect(fetched.count == 1)
        #expect(fetched.first?.amountMinor == -2000)
    }

    @Test("Upsert updates categoryRaw when categoryOverridden == false")
    func upsertUpdatesCategoryNotOverridden() async throws {
        let container = try makeInMemoryContainer()
        let repo = TransactionRepository(context: container.mainContext)

        let original = makeTx(id: "t1", categoryRaw: SpendingCategory.groceries.rawValue, categoryOverridden: false)
        try await repo.upsert(transactions: [original])

        let updated = makeTx(id: "t1", categoryRaw: SpendingCategory.cafe.rawValue, categoryOverridden: false)
        try await repo.upsert(transactions: [updated])

        let fetched = try await repo.fetchTransactions()
        #expect(fetched.first?.categoryRaw == SpendingCategory.cafe.rawValue)
    }

    @Test("Upsert does NOT update categoryRaw when categoryOverridden == true")
    func upsertPreservesOverriddenCategory() async throws {
        let container = try makeInMemoryContainer()
        let repo = TransactionRepository(context: container.mainContext)

        // Початкова: категорія встановлена вручну
        let original = makeTx(id: "t1", categoryRaw: SpendingCategory.entertainment.rawValue, categoryOverridden: false)
        try await repo.upsert(transactions: [original])

        // Позначаємо як overridden безпосередньо на збережений об'єкт
        let fetched1 = try await repo.fetchTransactions()
        fetched1.first?.categoryOverridden = true
        fetched1.first?.categoryRaw = SpendingCategory.health.rawValue
        try container.mainContext.save()

        // Спроба перезапису категорії через upsert із новою категорією
        let newSyncTx = makeTx(id: "t1", categoryRaw: SpendingCategory.transport.rawValue, categoryOverridden: false)
        try await repo.upsert(transactions: [newSyncTx])

        let fetched2 = try await repo.fetchTransactions()
        // Категорія повинна залишитись .health (встановлена вручну)
        #expect(fetched2.first?.categoryRaw == SpendingCategory.health.rawValue)
        // Але inші поля (amountMinor) — оновлюються
        #expect(fetched2.first?.categoryOverridden == true)
    }

    @Test("Upsert updates other fields even when categoryOverridden == true")
    func upsertUpdatesNonCategoryFieldsWhenOverridden() async throws {
        let container = try makeInMemoryContainer()
        let repo = TransactionRepository(context: container.mainContext)

        let original = makeTx(id: "t1", amountMinor: -1000, categoryOverridden: false)
        try await repo.upsert(transactions: [original])

        // Позначаємо overridden
        let fetched1 = try await repo.fetchTransactions()
        fetched1.first?.categoryOverridden = true
        try container.mainContext.save()

        // Нова сума, але та сама ID
        let updated = makeTx(id: "t1", amountMinor: -9999, categoryRaw: SpendingCategory.cafe.rawValue)
        try await repo.upsert(transactions: [updated])

        let fetched2 = try await repo.fetchTransactions()
        // amountMinor оновилось
        #expect(fetched2.first?.amountMinor == -9999)
        // categoryOverridden залишився true
        #expect(fetched2.first?.categoryOverridden == true)
    }

    @Test("Mixed insert+update in single upsert call works correctly")
    func mixedInsertAndUpdate() async throws {
        let container = try makeInMemoryContainer()
        let repo = TransactionRepository(context: container.mainContext)

        let existing = makeTx(id: "t1", amountMinor: -100)
        try await repo.upsert(transactions: [existing])

        // t1 оновлення + t2 нова
        let mixed = [
            makeTx(id: "t1", amountMinor: -200),
            makeTx(id: "t2", amountMinor: -300)
        ]
        try await repo.upsert(transactions: mixed)

        let fetched = try await repo.fetchTransactions()
        #expect(fetched.count == 2)
        let t1 = fetched.first { $0.id == "t1" }
        let t2 = fetched.first { $0.id == "t2" }
        #expect(t1?.amountMinor == -200)
        #expect(t2?.amountMinor == -300)
    }
}

// MARK: - Delete / "Видалити дані" tests

@Suite("TransactionRepository: full data deletion", .serialized)
@MainActor
struct TransactionRepositoryDeleteTests {

    @Test("Delete all transactions and accounts → fetch returns empty")
    func deleteAllData() async throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext

        // Наповнення
        let account = makeAccount(id: "acc1")
        context.insert(account)
        let txs = [makeTx(id: "t1"), makeTx(id: "t2"), makeTx(id: "t3")]
        txs.forEach { context.insert($0) }
        try context.save()

        // Перевірка що дані є
        let beforeTxFetch = try context.fetch(FetchDescriptor<Transaction>())
        let beforeAccFetch = try context.fetch(FetchDescriptor<BankAccount>())
        #expect(beforeTxFetch.count == 3)
        #expect(beforeAccFetch.count == 1)

        // "Видалити дані" — як у SettingsView
        try context.delete(model: Transaction.self)
        try context.delete(model: BankAccount.self)
        try context.save()

        // Перевірка що все порожньо
        let afterTxFetch = try context.fetch(FetchDescriptor<Transaction>())
        let afterAccFetch = try context.fetch(FetchDescriptor<BankAccount>())
        #expect(afterTxFetch.isEmpty)
        #expect(afterAccFetch.isEmpty)
    }

    @Test("Delete single transaction by ID")
    func deleteSingleTransaction() async throws {
        let container = try makeInMemoryContainer()
        let repo = TransactionRepository(context: container.mainContext)

        let txs = [makeTx(id: "t1"), makeTx(id: "t2")]
        try await repo.upsert(transactions: txs)

        try await repo.delete(transactionID: "t1")

        let fetched = try await repo.fetchTransactions()
        #expect(fetched.count == 1)
        #expect(fetched.first?.id == "t2")
    }

    @Test("Delete non-existent transaction ID → no crash, count unchanged")
    func deleteNonExistentTransaction() async throws {
        let container = try makeInMemoryContainer()
        let repo = TransactionRepository(context: container.mainContext)

        let txs = [makeTx(id: "t1")]
        try await repo.upsert(transactions: txs)

        // Спроба видалити неіснуючий ID — не повинна кидати
        try await repo.delete(transactionID: "does-not-exist")

        let fetched = try await repo.fetchTransactions()
        #expect(fetched.count == 1)
    }

    @Test("Upsert accounts → fetchAccounts returns all")
    func upsertAndFetchAccounts() async throws {
        let container = try makeInMemoryContainer()
        let repo = TransactionRepository(context: container.mainContext)

        let accounts = [makeAccount(id: "acc1"), makeAccount(id: "acc2")]
        try await repo.upsert(accounts: accounts)

        let fetched = try await repo.fetchAccounts()
        #expect(fetched.count == 2)
    }

    @Test("Account upsert: update balanceMinor of existing account")
    func accountUpsertUpdatesBalance() async throws {
        let container = try makeInMemoryContainer()
        let repo = TransactionRepository(context: container.mainContext)

        let original = makeAccount(id: "acc1", balanceMinor: 100_000)
        try await repo.upsert(accounts: [original])

        let updated = makeAccount(id: "acc1", balanceMinor: 999_000)
        try await repo.upsert(accounts: [updated])

        let fetched = try await repo.fetchAccounts()
        #expect(fetched.count == 1)
        #expect(fetched.first?.balanceMinor == 999_000)
    }
}
