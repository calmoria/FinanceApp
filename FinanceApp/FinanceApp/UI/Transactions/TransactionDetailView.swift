// TransactionDetailView.swift
// Екран деталей транзакції зі зміною категорії.

import SwiftUI
import SwiftData

struct TransactionDetailView: View {

    let transaction: Transaction
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        TransactionDetailContent(transaction: transaction, modelContext: modelContext)
    }
}

// MARK: - Основний вміст

private struct TransactionDetailContent: View {

    @State private var viewModel: TransactionDetailViewModel

    init(transaction: Transaction, modelContext: ModelContext) {
        _viewModel = State(initialValue: TransactionDetailViewModel(
            transaction: transaction,
            context: modelContext
        ))
    }

    var body: some View {
        List {
            // Секція з сумою та описом
            Section {
                amountSection
            }

            // Секція деталей
            Section {
                detailRows
            }

            // Секція вибору категорії
            Section(header: Text("transaction.category_label", tableName: "Localizable")) {
                categoryPicker
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Text("transaction.detail_title", tableName: "Localizable"))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: viewModel.selectedCategory) { _, _ in
            viewModel.saveCategory()
        }
    }

    // MARK: - Секція суми

    private var amountSection: some View {
        VStack(spacing: Theme.Spacing.sm) {
            HStack(spacing: Theme.Spacing.sm) {
                CategoryBadge(category: viewModel.transaction.category, size: 52)

                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.transaction.descriptionText)
                        .font(Theme.Font.title)
                        .lineLimit(2)

                    if viewModel.transaction.categoryOverridden {
                        Label(
                            String(localized: "transaction.category_overridden"),
                            systemImage: "pencil.circle"
                        )
                        .font(Theme.Font.caption)
                        .foregroundStyle(Theme.Color.brandPrimary)
                    }
                }

                Spacer()
            }

            HStack {
                Spacer()
                AmountText(
                    amount: viewModel.transaction.amount,
                    currencyCode: viewModel.transaction.currencyCode,
                    font: .title2.weight(.bold)
                )
            }
        }
        .padding(.vertical, Theme.Spacing.sm)
        .listRowBackground(Color(.secondarySystemGroupedBackground))
    }

    // MARK: - Рядки деталей

    private var detailRows: some View {
        Group {
            DetailRow(
                label: "transaction.date_label",
                value: viewModel.transaction.date.formatted(.dateTime.day().month(.wide).year().hour().minute())
            )

            DetailRow(
                label: "transaction.balance_label",
                value: MoneyFormatter.format(
                    Decimal(viewModel.transaction.balanceMinor) / 100,
                    currencyCode: viewModel.transaction.currencyCode
                )
            )

            if viewModel.transaction.mcc != 0 {
                DetailRow(
                    label: "transaction.mcc_label",
                    value: "\(viewModel.transaction.mcc)"
                )
            }
        }
        .listRowBackground(Color(.secondarySystemGroupedBackground))
    }

    // MARK: - Пікер категорії

    private var categoryPicker: some View {
        ForEach(SpendingCategory.allCases, id: \.rawValue) { category in
            Button {
                viewModel.selectedCategory = category
            } label: {
                HStack(spacing: Theme.Spacing.sm) {
                    CategoryBadge(category: category, size: 32)

                    Text(category.titleKey)
                        .font(Theme.Font.body)
                        .foregroundStyle(.primary)

                    Spacer()

                    if viewModel.selectedCategory == category {
                        Image(systemName: "checkmark")
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(Theme.Color.brandPrimary)
                    }
                }
            }
            .listRowBackground(Color(.secondarySystemGroupedBackground))
        }
    }
}

// MARK: - Рядок деталі

private struct DetailRow: View {
    let label: LocalizedStringKey
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(Theme.Font.body)
                .foregroundStyle(.secondary)

            Spacer()

            Text(value)
                .font(Theme.Font.body)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.trailing)
        }
    }
}

// MARK: - Preview

#Preview {
    let transaction = MockTransactionRepository.mockTransactions.first!
    NavigationStack {
        TransactionDetailView(transaction: transaction)
    }
    .modelContainer(for: [BankAccount.self, Transaction.self], inMemory: true)
}
