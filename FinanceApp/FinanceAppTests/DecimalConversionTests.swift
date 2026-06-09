// DecimalConversionTests.swift
// Тести точності перетворення копійок (minor units) ↔ Decimal.
// Жодних Double у шляху — перевіряємо що Decimal(Int)/100 не втрачає копійки.

import Testing
import Foundation
@testable import FinanceApp

// MARK: - Helpers

private func makeTransaction(amountMinor: Int, balanceMinor: Int = 0) -> Transaction {
    Transaction(
        id: "t-\(amountMinor)",
        date: Date(timeIntervalSince1970: 1_700_000_000),
        amountMinor: amountMinor,
        currencyCode: 980,
        mcc: 5411,
        descriptionText: "Test",
        balanceMinor: balanceMinor,
        categoryRaw: SpendingCategory.other.rawValue
    )
}

private func makeAccount(balanceMinor: Int) -> BankAccount {
    BankAccount(
        id: "acc-\(balanceMinor)",
        maskedPan: nil,
        type: "black",
        currencyCode: 980,
        balanceMinor: balanceMinor,
        creditLimitMinor: 0
    )
}

// MARK: - Transaction.amount (amountMinor → Decimal)

@Suite("Transaction amount Decimal conversion")
struct TransactionDecimalTests {

    @Test("Typical expense: -1550 → -15.50")
    func typicalExpense() {
        let tx = makeTransaction(amountMinor: -1550)
        #expect(tx.amount == Decimal(string: "-15.50")!)
    }

    @Test("Large income: 25_000_00 → 25000.00")
    func largeIncome() {
        let tx = makeTransaction(amountMinor: 2_500_000)
        #expect(tx.amount == Decimal(string: "25000.00")!)
    }

    @Test("One kopiika expense: -1 → -0.01")
    func singleKopiika() {
        let tx = makeTransaction(amountMinor: -1)
        #expect(tx.amount == Decimal(string: "-0.01")!)
    }

    @Test("One kopiika income: 1 → 0.01")
    func singleKopiikaIncome() {
        let tx = makeTransaction(amountMinor: 1)
        #expect(tx.amount == Decimal(string: "0.01")!)
    }

    @Test("Zero amount → 0.00")
    func zeroAmount() {
        let tx = makeTransaction(amountMinor: 0)
        #expect(tx.amount == Decimal(0))
    }

    @Test("Large integer: -100_000_00 → -100000.00 (no Double rounding)")
    func largeExpenseNoDoubleError() {
        let tx = makeTransaction(amountMinor: -10_000_000)
        // Якщо б використовувався Double: 10_000_000 / 100.0 = 100000.0 — ОК,
        // але для 10_000_001 Double може дати 100000.01 або не дати.
        // Decimal обов'язковий — перевіряємо відсутність похибки.
        #expect(tx.amount == Decimal(string: "-100000.00")!)
    }

    @Test("-999_99 → -999.99 (boundary under 1000)")
    func nearThousand() {
        let tx = makeTransaction(amountMinor: -99999)
        #expect(tx.amount == Decimal(string: "-999.99")!)
    }

    @Test("isExpense is true for negative amount")
    func isExpenseNegative() {
        let tx = makeTransaction(amountMinor: -500)
        #expect(tx.isExpense == true)
    }

    @Test("isExpense is false for positive amount")
    func isExpensePositive() {
        let tx = makeTransaction(amountMinor: 500)
        #expect(tx.isExpense == false)
    }

    @Test("isExpense is false for zero amount")
    func isExpenseZero() {
        let tx = makeTransaction(amountMinor: 0)
        #expect(tx.isExpense == false)
    }

    @Test("Amount Decimal has exact scale — no floating artefacts")
    func decimalScaleExact() {
        // Перевіряємо через NSDecimalNumber порівняння рядків
        let tx = makeTransaction(amountMinor: -333)
        let asString = "\(tx.amount)"
        // -3.33 — не -3.3300000000000000001 і не -3.32999...
        #expect(asString == "-3.33")
    }
}

// MARK: - BankAccount.balance (balanceMinor → Decimal)

@Suite("BankAccount balance Decimal conversion")
struct BankAccountDecimalTests {

    @Test("Positive balance: 125_000 → 1250.00")
    func positiveBalance() {
        let acc = makeAccount(balanceMinor: 125_000)
        #expect(acc.balance == Decimal(string: "1250.00")!)
    }

    @Test("Zero balance → 0")
    func zeroBalance() {
        let acc = makeAccount(balanceMinor: 0)
        #expect(acc.balance == Decimal(0))
    }

    @Test("Negative balance (credit debt): -50_00 → -50.00")
    func negativeBalance() {
        let acc = makeAccount(balanceMinor: -5000)
        #expect(acc.balance == Decimal(string: "-50.00")!)
    }

    @Test("One kopiika: 1 → 0.01")
    func oneKopiika() {
        let acc = makeAccount(balanceMinor: 1)
        #expect(acc.balance == Decimal(string: "0.01")!)
    }

    @Test("Credit limit conversion: 100_000_00 → 100000.00")
    func creditLimitConversion() {
        let acc = BankAccount(
            id: "acc-limit",
            maskedPan: nil,
            type: "platinum",
            currencyCode: 980,
            balanceMinor: 0,
            creditLimitMinor: 10_000_000
        )
        #expect(acc.creditLimit == Decimal(string: "100000.00")!)
    }
}
