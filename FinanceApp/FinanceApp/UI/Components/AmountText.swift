// AmountText.swift
// Текстовий компонент для відображення суми транзакції.
// Колір залежить від знаку: витрата → червоний, дохід → зелений.

import SwiftUI

/// Форматований текст суми з кольоровим кодуванням.
struct AmountText: View {
    let amount: Decimal
    let currencyCode: Int
    var font: Font = Theme.Font.body

    var body: some View {
        Text(MoneyFormatter.format(amount, currencyCode: currencyCode))
            .font(font)
            .fontWeight(amount < 0 ? .regular : .semibold)
            .foregroundStyle(amount < 0 ? Theme.Color.expense : Theme.Color.income)
    }
}

#Preview {
    VStack(spacing: 12) {
        AmountText(amount: Decimal(-89), currencyCode: 980)
        AmountText(amount: Decimal(25000), currencyCode: 980)
        AmountText(amount: Decimal(-32.5), currencyCode: 840)
    }
    .padding()
}
