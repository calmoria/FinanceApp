// MonobankNormalizer.swift
// Перетворення DTO з Monobank API на доменні моделі (Transaction, BankAccount).
//
// Логіка категорії:
//   1. Якщо amountMinor > 0 (поповнення/дохід) → .income (незалежно від MCC)
//   2. Якщо amountMinor < 0 (витрата) → MCCMapper.category(forMCC:)
//   3. amountMinor == 0 → .other (технічна транзакція з нульовою сумою)
//
// Виняток для .income: p2p-перекази на рахунок (MCC 6536/6538/6012/4829)
// з додатньою сумою залишаємо .income, бо це поповнення.
// Перекази З рахунку (від'ємна сума) → .transfers через MCCMapper.

import Foundation

/// Функції нормалізації відповідей Monobank у доменні моделі.
enum MonobankNormalizer {

    // MARK: - Transaction

    /// Створює Transaction з DTO виписки.
    /// - Parameters:
    ///   - dto: сирий елемент виписки від Monobank API
    ///   - account: рахунок, до якого прив'язати транзакцію (може бути nil при початковому імпорті)
    static func transaction(
        from dto: MonobankStatementItemDTO,
        account: BankAccount?
    ) -> Transaction {
        let date = Date(timeIntervalSince1970: TimeInterval(dto.time))
        let categoryRaw = resolveCategory(amountMinor: dto.amount, mcc: dto.mcc).rawValue

        return Transaction(
            id:              dto.id,
            date:            date,
            amountMinor:     dto.amount,
            currencyCode:    dto.currencyCode,
            mcc:             dto.mcc,
            descriptionText: dto.description,
            balanceMinor:    dto.balance,
            categoryRaw:     categoryRaw,
            categoryOverridden: false,
            account:         account
        )
    }

    // MARK: - BankAccount

    /// Створює BankAccount з DTO рахунку.
    /// Якщо рахунок має кілька maskedPan — беремо перший як основний.
    static func bankAccount(from dto: MonobankAccountDTO) -> BankAccount {
        BankAccount(
            id:               dto.id,
            maskedPan:        dto.maskedPan.first,
            type:             dto.type,
            currencyCode:     dto.currencyCode,
            balanceMinor:     dto.balance,
            creditLimitMinor: dto.creditLimit
        )
    }

    // MARK: - Приватна логіка категорії

    /// Визначає категорію транзакції за сумою та MCC.
    private static func resolveCategory(amountMinor: Int, mcc: Int) -> SpendingCategory {
        if amountMinor > 0 {
            // Будь-яке поповнення рахунку — income
            return .income
        } else if amountMinor < 0 {
            // Витрата — делегуємо MCCMapper
            return MCCMapper.category(forMCC: mcc)
        } else {
            // Нульова сума — технічна операція
            return .other
        }
    }
}
