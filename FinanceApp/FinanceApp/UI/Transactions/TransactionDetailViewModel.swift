// TransactionDetailViewModel.swift
// ViewModel для екрану деталей транзакції.
// Відповідає за зміну категорії та збереження.

import Foundation
import SwiftData

/// ViewModel для TransactionDetailView.
@Observable
@MainActor
final class TransactionDetailViewModel {

    // MARK: - Стан

    /// Поточна вибрана категорія
    var selectedCategory: SpendingCategory

    /// Транзакція, яку редагуємо
    private(set) var transaction: Transaction

    /// ModelContext для збереження змін
    private let context: ModelContext

    // MARK: - Ініціалізатор

    init(transaction: Transaction, context: ModelContext) {
        self.transaction = transaction
        self.context = context
        self.selectedCategory = transaction.category
    }

    // MARK: - Публічний API

    /// Зберігає вибрану категорію у транзакцію.
    /// Встановлює categoryOverridden = true.
    func saveCategory() {
        guard selectedCategory != transaction.category else { return }
        transaction.categoryRaw = selectedCategory.rawValue
        transaction.categoryOverridden = true
        try? context.save()
    }
}
