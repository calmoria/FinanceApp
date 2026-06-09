// MonobankNormalizerTests.swift
// Тести нормалізації DTO → доменні моделі.
// Фіксовані JSON-рядки, без мережі. JSONDecoder → DTO → Transaction/BankAccount.

import Testing
import Foundation
@testable import FinanceApp

// MARK: - JSON fixtures

private let statementItemExpenseJSON = """
{
    "id": "ZuHWDdp2of8vL",
    "time": 1717776000,
    "description": "SILPO",
    "mcc": 5411,
    "originalMcc": 5411,
    "amount": -32500,
    "operationAmount": -32500,
    "currencyCode": 980,
    "commissionRate": 0,
    "cashbackAmount": 0,
    "balance": 125000,
    "hold": false,
    "receiptId": null,
    "counterName": null
}
"""

private let statementItemIncomeJSON = """
{
    "id": "salary-june-2026",
    "time": 1717948800,
    "description": "Переказ від ТОВ Компанія",
    "mcc": 0,
    "originalMcc": 0,
    "amount": 2500000,
    "operationAmount": 2500000,
    "currencyCode": 980,
    "commissionRate": 0,
    "cashbackAmount": 0,
    "balance": 2625000,
    "hold": false,
    "receiptId": null,
    "counterName": "ТОВ Компанія"
}
"""

private let statementItemHoldJSON = """
{
    "id": "hold-pending-001",
    "time": 1717862400,
    "description": "Amazon",
    "mcc": 5999,
    "originalMcc": 5999,
    "amount": -89900,
    "operationAmount": -89900,
    "currencyCode": 980,
    "commissionRate": 0,
    "cashbackAmount": 0,
    "balance": 2535100,
    "hold": true,
    "receiptId": null,
    "counterName": null
}
"""

private let statementItemZeroAmountJSON = """
{
    "id": "zero-tx-001",
    "time": 1717862400,
    "description": "Технічна операція",
    "mcc": 0,
    "originalMcc": 0,
    "amount": 0,
    "operationAmount": 0,
    "currencyCode": 980,
    "commissionRate": 0,
    "cashbackAmount": 0,
    "balance": 2625000,
    "hold": false,
    "receiptId": null,
    "counterName": null
}
"""

private let clientInfoJSON = """
{
    "clientId": "abc123XYZ",
    "name": "Іван Тест",
    "webHookUrl": null,
    "permissions": "psfj",
    "accounts": [
        {
            "id": "acc-uah-001",
            "sendId": "send-001",
            "balance": 2625000,
            "creditLimit": 0,
            "type": "black",
            "currencyCode": 980,
            "cashbackType": "Miles",
            "maskedPan": ["4441 **** **** 1234"],
            "iban": "UA12345678901234567890123456"
        },
        {
            "id": "acc-usd-002",
            "sendId": null,
            "balance": 50000,
            "creditLimit": 0,
            "type": "white",
            "currencyCode": 840,
            "cashbackType": null,
            "maskedPan": ["5375 **** **** 5678"],
            "iban": null
        }
    ]
}
"""

// MARK: - Helpers

private let decoder: JSONDecoder = {
    let d = JSONDecoder()
    d.keyDecodingStrategy = .useDefaultKeys
    return d
}()

private func decodeStatementItem(_ json: String) throws -> MonobankStatementItemDTO {
    try decoder.decode(MonobankStatementItemDTO.self, from: Data(json.utf8))
}

// MARK: - Tests

@Suite("MonobankNormalizer: DTO → Transaction")
struct MonobankNormalizerTransactionTests {

    // MARK: Expense item decoding + normalization

    @Test("Expense item: JSON decodes correctly")
    func expenseItemDecodes() throws {
        let dto = try decodeStatementItem(statementItemExpenseJSON)
        #expect(dto.id == "ZuHWDdp2of8vL")
        #expect(dto.time == 1717776000)
        #expect(dto.description == "SILPO")
        #expect(dto.mcc == 5411)
        #expect(dto.amount == -32500)
        #expect(dto.currencyCode == 980)
        #expect(dto.balance == 125000)
        #expect(dto.hold == false)
    }

    @Test("Expense normalizer: amountMinor stored exactly")
    func expenseAmountMinorStored() throws {
        let dto = try decodeStatementItem(statementItemExpenseJSON)
        let tx = MonobankNormalizer.transaction(from: dto, account: nil)
        #expect(tx.amountMinor == -32500)
    }

    @Test("Expense normalizer: amount Decimal = -325.00")
    func expenseAmountDecimal() throws {
        let dto = try decodeStatementItem(statementItemExpenseJSON)
        let tx = MonobankNormalizer.transaction(from: dto, account: nil)
        #expect(tx.amount == Decimal(string: "-325.00")!)
    }

    @Test("Expense normalizer: category = .groceries (MCC 5411)")
    func expenseCategoryGroceries() throws {
        let dto = try decodeStatementItem(statementItemExpenseJSON)
        let tx = MonobankNormalizer.transaction(from: dto, account: nil)
        #expect(tx.category == .groceries)
    }

    @Test("Expense normalizer: date maps from unix timestamp")
    func expenseDateMapping() throws {
        let dto = try decodeStatementItem(statementItemExpenseJSON)
        let tx = MonobankNormalizer.transaction(from: dto, account: nil)
        let expected = Date(timeIntervalSince1970: 1717776000)
        #expect(tx.date == expected)
    }

    @Test("Expense normalizer: balanceMinor stored correctly")
    func expenseBalanceMinor() throws {
        let dto = try decodeStatementItem(statementItemExpenseJSON)
        let tx = MonobankNormalizer.transaction(from: dto, account: nil)
        #expect(tx.balanceMinor == 125000)
    }

    @Test("Expense normalizer: isExpense = true")
    func expenseIsExpense() throws {
        let dto = try decodeStatementItem(statementItemExpenseJSON)
        let tx = MonobankNormalizer.transaction(from: dto, account: nil)
        #expect(tx.isExpense == true)
    }

    @Test("Expense normalizer: categoryOverridden = false by default")
    func expenseCategoryNotOverridden() throws {
        let dto = try decodeStatementItem(statementItemExpenseJSON)
        let tx = MonobankNormalizer.transaction(from: dto, account: nil)
        #expect(tx.categoryOverridden == false)
    }

    // MARK: Income item

    @Test("Income item: amount > 0 → category = .income (ignores mcc=0)")
    func incomeCategory() throws {
        let dto = try decodeStatementItem(statementItemIncomeJSON)
        let tx = MonobankNormalizer.transaction(from: dto, account: nil)
        #expect(tx.category == .income)
        #expect(tx.isExpense == false)
    }

    @Test("Income item: amountMinor = 2500000, amount = 25000.00")
    func incomeAmount() throws {
        let dto = try decodeStatementItem(statementItemIncomeJSON)
        let tx = MonobankNormalizer.transaction(from: dto, account: nil)
        #expect(tx.amountMinor == 2_500_000)
        #expect(tx.amount == Decimal(string: "25000.00")!)
    }

    // MARK: Hold item

    @Test("Hold item: hold=true still maps normally (shopping MCC 5999)")
    func holdItemMapsToShopping() throws {
        let dto = try decodeStatementItem(statementItemHoldJSON)
        let tx = MonobankNormalizer.transaction(from: dto, account: nil)
        #expect(tx.category == .shopping)
        #expect(tx.isExpense == true)
    }

    @Test("Hold item: amount = -899.00")
    func holdItemAmount() throws {
        let dto = try decodeStatementItem(statementItemHoldJSON)
        let tx = MonobankNormalizer.transaction(from: dto, account: nil)
        #expect(tx.amount == Decimal(string: "-899.00")!)
    }

    // MARK: Zero amount

    @Test("Zero amount → category = .other")
    func zeroAmountCategory() throws {
        let dto = try decodeStatementItem(statementItemZeroAmountJSON)
        let tx = MonobankNormalizer.transaction(from: dto, account: nil)
        #expect(tx.category == .other)
        #expect(tx.amountMinor == 0)
    }

    // MARK: Field mapping completeness

    @Test("normalizer maps id, mcc, currencyCode, descriptionText correctly")
    func fieldMappingCompleteness() throws {
        let dto = try decodeStatementItem(statementItemExpenseJSON)
        let tx = MonobankNormalizer.transaction(from: dto, account: nil)
        #expect(tx.id == "ZuHWDdp2of8vL")
        #expect(tx.mcc == 5411)
        #expect(tx.currencyCode == 980)
        #expect(tx.descriptionText == "SILPO")
    }

    // MARK: Income on transfer MCC stays .income

    @Test("Positive amount on transfer MCC (6536) → .income, not .transfers")
    func positiveTransferMCCisIncome() {
        // Перевірка: поповнення P2P → income, а не transfers
        let dto = MonobankStatementItemDTO(
            id: "p2p-incoming",
            time: 1717776000,
            description: "Від Андрія",
            mcc: 6536,
            originalMcc: 6536,
            amount: 100_000,   // позитивна сума — поповнення
            operationAmount: 100_000,
            currencyCode: 980,
            commissionRate: 0,
            cashbackAmount: 0,
            balance: 200_000,
            hold: false,
            receiptId: nil,
            counterName: "Андрій"
        )
        let tx = MonobankNormalizer.transaction(from: dto, account: nil)
        #expect(tx.category == .income)
    }
}

// MARK: - BankAccount normalization

@Suite("MonobankNormalizer: DTO → BankAccount")
struct MonobankNormalizerAccountTests {

    @Test("Client info JSON decodes all accounts")
    func clientInfoDecodesAccounts() throws {
        let dto = try decoder.decode(MonobankClientInfoDTO.self, from: Data(clientInfoJSON.utf8))
        #expect(dto.accounts.count == 2)
        #expect(dto.clientId == "abc123XYZ")
        #expect(dto.name == "Іван Тест")
    }

    @Test("UAH account mapped correctly")
    func uahAccountMapping() throws {
        let dto = try decoder.decode(MonobankClientInfoDTO.self, from: Data(clientInfoJSON.utf8))
        let accDTO = dto.accounts[0]
        let account = MonobankNormalizer.bankAccount(from: accDTO)
        #expect(account.id == "acc-uah-001")
        #expect(account.currencyCode == 980)
        #expect(account.type == "black")
        #expect(account.balanceMinor == 2_625_000)
        #expect(account.balance == Decimal(string: "26250.00")!)
        #expect(account.maskedPan == "4441 **** **** 1234")
        #expect(account.creditLimitMinor == 0)
    }

    @Test("USD account mapped correctly")
    func usdAccountMapping() throws {
        let dto = try decoder.decode(MonobankClientInfoDTO.self, from: Data(clientInfoJSON.utf8))
        let accDTO = dto.accounts[1]
        let account = MonobankNormalizer.bankAccount(from: accDTO)
        #expect(account.id == "acc-usd-002")
        #expect(account.currencyCode == 840)
        #expect(account.type == "white")
        #expect(account.balanceMinor == 50000)
        #expect(account.balance == Decimal(string: "500.00")!)
    }

    @Test("Account with multiple maskedPan uses first element")
    func multipleMaskedPanUsesFirst() {
        // Перевіряємо логіку вибору першого maskedPan
        let multiPanJSON = """
        {
            "id": "multi-pan",
            "sendId": null,
            "balance": 0,
            "creditLimit": 0,
            "type": "iron",
            "currencyCode": 980,
            "cashbackType": null,
            "maskedPan": ["4441 **** **** 1111", "5555 **** **** 2222"],
            "iban": null
        }
        """
        let accDTO = try! decoder.decode(MonobankAccountDTO.self, from: Data(multiPanJSON.utf8))
        let account = MonobankNormalizer.bankAccount(from: accDTO)
        #expect(account.maskedPan == "4441 **** **** 1111")
    }

    @Test("Account with empty maskedPan → maskedPan is nil")
    func emptyMaskedPanIsNil() {
        let noCardJSON = """
        {
            "id": "no-card",
            "sendId": null,
            "balance": 0,
            "creditLimit": 0,
            "type": "fop",
            "currencyCode": 980,
            "cashbackType": null,
            "maskedPan": [],
            "iban": null
        }
        """
        let accDTO = try! decoder.decode(MonobankAccountDTO.self, from: Data(noCardJSON.utf8))
        let account = MonobankNormalizer.bankAccount(from: accDTO)
        #expect(account.maskedPan == nil)
    }
}

// MARK: - Empty statement

@Suite("MonobankNormalizer: edge cases")
struct MonobankNormalizerEdgeCaseTests {

    @Test("Empty statement array → zero transactions produced")
    func emptyStatementArray() throws {
        let emptyArrayJSON = "[]"
        let dtos = try decoder.decode([MonobankStatementItemDTO].self, from: Data(emptyArrayJSON.utf8))
        let transactions = dtos.map { MonobankNormalizer.transaction(from: $0, account: nil) }
        #expect(transactions.isEmpty)
    }

    @Test("Return transaction: positive amount on expense MCC → .income")
    func returnTransactionIsIncome() {
        // Магазин робить повернення — сума додатна, хоча MCC 5412 (groceries)
        let dto = MonobankStatementItemDTO(
            id: "return-001",
            time: 1717776000,
            description: "ATB Повернення",
            mcc: 5412,
            originalMcc: 5412,
            amount: 15_00,   // позитивне — повернення
            operationAmount: 15_00,
            currencyCode: 980,
            commissionRate: 0,
            cashbackAmount: 0,
            balance: 100_000,
            hold: false,
            receiptId: nil,
            counterName: nil
        )
        let tx = MonobankNormalizer.transaction(from: dto, account: nil)
        // За специфікацією: amount > 0 → .income (незалежно від MCC)
        #expect(tx.category == .income)
        #expect(tx.isExpense == false)
    }
}
