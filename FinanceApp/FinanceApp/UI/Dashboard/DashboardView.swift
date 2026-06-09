// DashboardView.swift
// Екран дашборду: донат-графік витрат, сводки та вибір периоду.

import SwiftUI
import SwiftData
import Charts

struct DashboardView: View {

    @Environment(\.modelContext) private var modelContext

    var body: some View {
        DashboardContent(modelContext: modelContext)
    }
}

// MARK: - Основний вміст

private struct DashboardContent: View {

    @State private var viewModel: DashboardViewModel

    init(modelContext: ModelContext) {
        let repository = TransactionRepository(context: modelContext)
        _viewModel = State(initialValue: DashboardViewModel(repository: repository))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Theme.Spacing.lg) {
                    // Вибір периоду
                    periodPicker

                    // Зводні картки
                    summaryCards

                    // Донат-графік
                    expensesChartSection

                    // Примітка про UAH
                    uahNote
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.vertical, Theme.Spacing.sm)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(Text("dashboard.title", tableName: "Localizable"))
            .navigationBarTitleDisplayMode(.large)
            .task { await viewModel.loadData() }
            .onChange(of: viewModel.selectedPeriod) { _, _ in
                Task { await viewModel.loadData() }
            }
        }
    }

    // MARK: - Вибір периоду

    private var periodPicker: some View {
        Picker(selection: $viewModel.selectedPeriod) {
            ForEach(DashboardPeriod.allCases) { period in
                Text(period.titleKey).tag(period)
            }
        } label: {
            EmptyView()
        }
        .pickerStyle(.segmented)
    }

    // MARK: - Зводні картки

    private var summaryCards: some View {
        HStack(spacing: Theme.Spacing.sm) {
            SummaryCard(
                titleKey: "dashboard.spent_label",
                amount: viewModel.totalExpenses,
                currencyCode: 980,
                color: Theme.Color.expense,
                systemImage: "arrow.up.circle.fill"
            )

            SummaryCard(
                titleKey: "dashboard.income_label",
                amount: viewModel.totalIncome,
                currencyCode: 980,
                color: Theme.Color.income,
                systemImage: "arrow.down.circle.fill"
            )
        }
    }

    // MARK: - Секція графіка витрат

    @ViewBuilder
    private var expensesChartSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text("dashboard.expenses_by_category", tableName: "Localizable")
                .font(Theme.Font.title)
                .padding(.horizontal, Theme.Spacing.xs)

            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 220)

            } else if viewModel.chartData.isEmpty {
                Text("dashboard.no_expenses", tableName: "Localizable")
                    .font(Theme.Font.body)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 120, alignment: .center)
                    .background(
                        RoundedRectangle(cornerRadius: Theme.CornerRadius.card)
                            .fill(Color(.secondarySystemGroupedBackground))
                    )

            } else {
                expensesDonutChart
                categoryLegend
            }
        }
        .padding(Theme.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: Theme.CornerRadius.card)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }

    // MARK: - Донат-графік

    private var expensesDonutChart: some View {
        Chart(viewModel.chartData) { item in
            SectorMark(
                angle: .value("Сума", NSDecimalNumber(decimal: item.total).doubleValue),
                innerRadius: .ratio(0.58),
                angularInset: 2.0
            )
            .foregroundStyle(item.category.color)
            .cornerRadius(4)
        }
        .frame(height: 220)
        .chartLegend(.hidden)
    }

    // MARK: - Легенда

    private var categoryLegend: some View {
        VStack(spacing: Theme.Spacing.xs) {
            ForEach(viewModel.chartData) { item in
                LegendRow(
                    item: item,
                    currencyCode: 980
                )
            }
        }
    }

    // MARK: - Примітка UAH

    private var uahNote: some View {
        HStack(spacing: Theme.Spacing.xs) {
            Image(systemName: "info.circle")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("dashboard.uah_only_note", tableName: "Localizable")
                .font(Theme.Font.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }
}

// MARK: - Зводна картка

private struct SummaryCard: View {
    let titleKey: LocalizedStringKey
    let amount: Decimal
    let currencyCode: Int
    let color: Color
    let systemImage: String

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack(spacing: Theme.Spacing.xs) {
                Image(systemName: systemImage)
                    .font(.callout)
                    .foregroundStyle(color)

                Text(titleKey)
                    .font(Theme.Font.caption)
                    .foregroundStyle(.secondary)
            }

            Text(MoneyFormatter.format(amount, currencyCode: currencyCode))
                .font(.title3.weight(.bold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Theme.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: Theme.CornerRadius.card)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
}

// MARK: - Рядок легенди

private struct LegendRow: View {
    let item: CategoryChartData
    let currencyCode: Int

    var body: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Circle()
                .fill(item.category.color)
                .frame(width: 10, height: 10)

            Text(item.category.titleKey)
                .font(Theme.Font.body)
                .lineLimit(1)

            Spacer()

            VStack(alignment: .trailing, spacing: 1) {
                Text(MoneyFormatter.format(item.total, currencyCode: currencyCode))
                    .font(Theme.Font.caption.weight(.semibold))

                Text(String(format: "%.1f%%", item.percentage))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Preview

#Preview {
    DashboardView()
        .modelContainer(for: [BankAccount.self, Transaction.self], inMemory: true)
}
