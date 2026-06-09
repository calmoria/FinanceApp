// TransactionsView.swift
// Екран списку транзакцій із групуванням по датах, pull-to-refresh та деталями.

import SwiftUI
import SwiftData

struct TransactionsView: View {

    @Environment(\.modelContext) private var modelContext

    var body: some View {
        TransactionsContentView(modelContext: modelContext)
    }
}

// MARK: - Основний вміст

private struct TransactionsContentView: View {

    @State private var viewModel: TransactionsViewModel

    init(modelContext: ModelContext) {
        let repository = TransactionRepository(context: modelContext)
        let syncService = MonobankSyncService(repository: repository)
        _viewModel = State(initialValue: TransactionsViewModel(
            repository: repository,
            syncService: syncService
        ))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                mainContent
            }
            .navigationTitle(Text("transactions.title", tableName: "Localizable"))
            .navigationBarTitleDisplayMode(.large)
            .toolbar { toolbarContent }
            .task { await viewModel.loadTransactions() }
        }
    }

    // MARK: - Вміст залежно від стану

    @ViewBuilder
    private var mainContent: some View {
        switch viewModel.loadingState {
        case .idle, .loading:
            if viewModel.groupedTransactions.isEmpty {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(.systemGroupedBackground))
            } else {
                transactionsList
            }

        case .loaded:
            if viewModel.groupedTransactions.isEmpty {
                EmptyStateView(
                    systemImage: "list.bullet.rectangle.fill",
                    title: "transactions.empty_title",
                    hint: "transactions.empty_hint"
                )
            } else {
                transactionsList
            }

        case .error(let message):
            VStack(spacing: 0) {
                ErrorBanner(
                    message: message,
                    onRetry: { Task { await viewModel.sync() } }
                )
                .padding(.top, Theme.Spacing.md)

                if viewModel.groupedTransactions.isEmpty {
                    EmptyStateView(
                        systemImage: "list.bullet.rectangle.fill",
                        title: "transactions.empty_title",
                        hint: "transactions.empty_hint"
                    )
                } else {
                    transactionsList
                }
            }
        }
    }

    // MARK: - Список транзакцій

    private var transactionsList: some View {
        List {
            // Банер помилки синхронізації
            if let syncError = viewModel.syncError {
                Section {
                    ErrorBanner(
                        message: syncError,
                        onRetry: { Task { await viewModel.sync() } },
                        onDismiss: { viewModel.dismissSyncError() }
                    )
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }
            }

            // Банери hold-попереджень
            if !viewModel.holdWarnings.isEmpty {
                Section {
                    ForEach(viewModel.holdWarnings, id: \.self) { warning in
                        WarningBanner(
                            message: warning,
                            onDismiss: { viewModel.dismissHoldWarnings() }
                        )
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    }
                }
            }

            // Групи по датах
            ForEach(viewModel.groupedTransactions, id: \.date) { group in
                Section(header: DateSectionHeader(date: group.date)) {
                    ForEach(group.transactions, id: \.id) { transaction in
                        NavigationLink {
                            TransactionDetailView(transaction: transaction)
                        } label: {
                            TransactionRow(transaction: transaction)
                        }
                        .listRowBackground(Color(.secondarySystemGroupedBackground))
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .refreshable {
            await viewModel.sync()
        }
    }

    // MARK: - Тулбар

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            if viewModel.isSyncing {
                ProgressView()
                    .tint(Theme.Color.brandPrimary)
            } else {
                Button {
                    Task { await viewModel.sync() }
                } label: {
                    Label(
                        String(localized: "transactions.refresh_button"),
                        systemImage: "arrow.clockwise"
                    )
                }
                .tint(Theme.Color.brandPrimary)
            }
        }
    }
}

// MARK: - Заголовок секції з датою

private struct DateSectionHeader: View {
    let date: Date

    var body: some View {
        Text(date, format: .dateTime.day().month(.wide).year())
            .font(Theme.Font.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .textCase(nil)
    }
}

// MARK: - Рядок транзакції

private struct TransactionRow: View {
    let transaction: Transaction

    var body: some View {
        HStack(spacing: Theme.Spacing.sm) {
            CategoryBadge(category: transaction.category, size: 44)

            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.descriptionText)
                    .font(Theme.Font.body)
                    .lineLimit(1)

                Text(transaction.date, format: .dateTime.hour().minute())
                    .font(Theme.Font.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            AmountText(
                amount: transaction.amount,
                currencyCode: transaction.currencyCode,
                font: Theme.Font.body.weight(.medium)
            )
        }
        .padding(.vertical, Theme.Spacing.xs)
    }
}

// MARK: - Preview

#Preview {
    TransactionsView()
        .modelContainer(for: [BankAccount.self, Transaction.self], inMemory: true)
}
