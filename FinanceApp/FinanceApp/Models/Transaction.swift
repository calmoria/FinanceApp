// Transaction.swift
// SwiftData модель фінансової транзакції.
// amountMinor — від'ємне число означає витрату, додатне — дохід/поповнення.
// Computed properties (amount, isExpense, category) НЕ зберігаються у SwiftData.

import Foundation
import SwiftData

/// Фінансова транзакція, синхронізована з Monobank API.
@Model
final class Transaction {

    // MARK: - Поля (специфікація архітектора)

    /// Унікальний ідентифікатор транзакції — використовується для дедублікації
    @Attribute(.unique) var id: String

    /// Дата і час транзакції
    var date: Date

    /// Сума у мінорних одиницях (від'ємна — витрата, додатна — дохід)
    var amountMinor: Int

    /// ISO 4217 числовий код валюти транзакції
    var currencyCode: Int

    /// Merchant Category Code (MCC) — код категорії торговця
    var mcc: Int

    /// Опис транзакції (назва магазину, контрагент тощо)
    var descriptionText: String

    /// Баланс рахунку після транзакції у мінорних одиницях
    var balanceMinor: Int

    /// Рядкове значення категорії — ключ SpendingCategory.rawValue
    var categoryRaw: String

    /// Чи категорія встановлена вручну користувачем (не перетирається при ресинку)
    var categoryOverridden: Bool = false

    /// Рахунок, до якого належить транзакція
    var account: BankAccount?

    // MARK: - Ініціалізатор

    init(
        id: String,
        date: Date,
        amountMinor: Int,
        currencyCode: Int,
        mcc: Int,
        descriptionText: String,
        balanceMinor: Int,
        categoryRaw: String,
        categoryOverridden: Bool = false,
        account: BankAccount? = nil
    ) {
        self.id = id
        self.date = date
        self.amountMinor = amountMinor
        self.currencyCode = currencyCode
        self.mcc = mcc
        self.descriptionText = descriptionText
        self.balanceMinor = balanceMinor
        self.categoryRaw = categoryRaw
        self.categoryOverridden = categoryOverridden
        self.account = account
    }

    // MARK: - Computed (UI-шар, не зберігаються у БД)

    /// Сума у Decimal для відображення (ділення на 100)
    var amount: Decimal {
        Decimal(amountMinor) / 100
    }

    /// Чи транзакція є витратою
    var isExpense: Bool {
        amountMinor < 0
    }

    /// Категорія транзакції, розпізнана зі збереженого рядка
    var category: SpendingCategory {
        SpendingCategory(raw: categoryRaw)
    }
}
