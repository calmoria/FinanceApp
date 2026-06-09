// BankAccount.swift
// SwiftData модель банківського рахунку.
// Баланси зберігаються в мінорних одиницях (копійках) — Int.
// Конвертація у Decimal відбувається тільки в UI-шарі.

import Foundation
import SwiftData

/// Банківський рахунок, синхронізований з Monobank API.
@Model
final class BankAccount {

    // MARK: - Поля (специфікація архітектора)

    /// Унікальний ідентифікатор рахунку від банку
    @Attribute(.unique) var id: String

    /// Маскований номер картки, наприклад «4441 **** **** 1234»
    var maskedPan: String?

    /// Тип рахунку («black», «white», «platinum», «iron», «fop», «yellow», «eAid»)
    var type: String

    /// ISO 4217 числовий код валюти (980 = UAH, 840 = USD і т.д.)
    var currencyCode: Int

    /// Поточний баланс у мінорних одиницях (копійках)
    var balanceMinor: Int

    /// Кредитний ліміт у мінорних одиницях (0 якщо немає)
    var creditLimitMinor: Int

    /// Транзакції, пов'язані з цим рахунком (cascade delete)
    @Relationship(deleteRule: .cascade, inverse: \Transaction.account)
    var transactions: [Transaction] = []

    // MARK: - Ініціалізатор

    init(
        id: String,
        maskedPan: String? = nil,
        type: String,
        currencyCode: Int,
        balanceMinor: Int,
        creditLimitMinor: Int = 0
    ) {
        self.id = id
        self.maskedPan = maskedPan
        self.type = type
        self.currencyCode = currencyCode
        self.balanceMinor = balanceMinor
        self.creditLimitMinor = creditLimitMinor
    }

    // MARK: - Computed (UI-шар, тільки читання)

    /// Баланс у Decimal для відображення (ділення на 100)
    var balance: Decimal {
        Decimal(balanceMinor) / 100
    }

    /// Кредитний ліміт у Decimal для відображення
    var creditLimit: Decimal {
        Decimal(creditLimitMinor) / 100
    }
}
