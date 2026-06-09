// MonobankDTO.swift
// Data Transfer Objects для відповідей Monobank API.
// Усі суми — цілі числа (мінорні одиниці, копійки).
// Усі часові мітки — unix seconds (Int).
// Ці типи ніколи не потрапляють у UI напряму — тільки через MonobankNormalizer.

import Foundation

// MARK: - /personal/client-info

/// Відповідь ендпоінту GET /personal/client-info
/// `nonisolated` — декодується всередині actor MonobankAPIClient (поза головним актором).
nonisolated struct MonobankClientInfoDTO: Decodable, Sendable {
    let clientId: String
    let name: String
    let webHookUrl: String?
    let permissions: String?
    let accounts: [MonobankAccountDTO]
    // jars навмисно не декодуємо — поза скоупом MVP
}

/// Один рахунок у відповіді client-info
nonisolated struct MonobankAccountDTO: Decodable, Sendable {
    let id: String
    let sendId: String?
    /// Поточний баланс у копійках (від'ємний = борг по кредитній картці)
    let balance: Int
    /// Кредитний ліміт у копійках (0 якщо немає)
    let creditLimit: Int
    /// Тип рахунку: "black", "white", "platinum", "iron", "fop", "yellow", "eAid"
    let type: String
    /// ISO 4217 числовий код валюти (980 = UAH, 840 = USD, 978 = EUR)
    let currencyCode: Int
    let cashbackType: String?
    /// Масковані номери карток прив'язаних до рахунку
    let maskedPan: [String]
    let iban: String?
}

// MARK: - /personal/statement/{account}/{from}/{to}

/// Один елемент виписки (транзакція)
nonisolated struct MonobankStatementItemDTO: Decodable, Sendable {
    let id: String
    /// Unix-секунди часу транзакції
    let time: Int
    let description: String
    let mcc: Int
    let originalMcc: Int
    /// Сума у копійках (від'ємна = витрата, додатна = поповнення)
    let amount: Int
    /// Сума операції у валюті операції (може відрізнятись від amount при конвертації)
    let operationAmount: Int
    /// ISO 4217 числовий код валюти транзакції
    let currencyCode: Int
    let commissionRate: Int
    let cashbackAmount: Int
    /// Баланс рахунку після транзакції у копійках
    let balance: Int
    /// true — транзакція ще на холді, може змінитись або скасуватись
    let hold: Bool
    let receiptId: String?
    let counterName: String?
}
