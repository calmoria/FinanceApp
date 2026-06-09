// SettingsView.swift
// Екран налаштувань — підключення Monobank (TokenSetupView) та інші опції.

import SwiftUI
import SwiftData

struct SettingsView: View {

    @Environment(\.modelContext) private var modelContext

    var body: some View {
        SettingsContent(modelContext: modelContext)
    }
}

// MARK: - Основний вміст

private struct SettingsContent: View {

    @State private var viewModel: TokenSetupViewModel

    init(modelContext: ModelContext) {
        _viewModel = State(initialValue: TokenSetupViewModel(context: modelContext))
    }

    var body: some View {
        NavigationStack {
            List {
                tokenSection
                if viewModel.dataDeletionFailed {
                    dataDeletionWarningSection
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(Text("settings.title", tableName: "Localizable"))
            .navigationBarTitleDisplayMode(.large)
            .task { viewModel.loadInitialState() }
            .confirmationDialog(
                String(localized: "token.disconnect_confirm_title"),
                isPresented: $viewModel.showDisconnectConfirmation,
                titleVisibility: .visible
            ) {
                Button(
                    String(localized: "token.disconnect_confirm_action"),
                    role: .destructive
                ) {
                    viewModel.disconnectAndDeleteData()
                }
                Button(String(localized: "common.cancel"), role: .cancel) {}
            } message: {
                Text("token.disconnect_confirm_message", tableName: "Localizable")
            }
        }
    }

    // MARK: - Секція попередження про неповне видалення даних

    @ViewBuilder
    private var dataDeletionWarningSection: some View {
        Section {
            HStack(alignment: .top, spacing: Theme.Spacing.sm) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(Theme.Color.warning)
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text("token.delete_data_failed", tableName: "Localizable")
                        .font(Theme.Font.caption)
                        .foregroundStyle(.primary)
                    Button(String(localized: "token.delete_data_retry")) {
                        viewModel.disconnectAndDeleteData()
                    }
                    .font(Theme.Font.caption.weight(.semibold))
                    .foregroundStyle(Theme.Color.brandPrimary)
                }
            }
            .padding(.vertical, Theme.Spacing.xs)
            .listRowBackground(Color(.secondarySystemGroupedBackground))
        }
    }

    // MARK: - Секція токена

    @ViewBuilder
    private var tokenSection: some View {
        Section(header: Text("token.title", tableName: "Localizable")) {
            switch viewModel.connectionState {
            case .disconnected, .error:
                disconnectedContent
            case .connecting:
                connectingContent
            case .connected:
                connectedContent
            }
        }
    }

    // MARK: - Стан: не підключено

    private var disconnectedContent: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            // Помилка якщо є
            if case .error(let message) = viewModel.connectionState {
                HStack(alignment: .top, spacing: Theme.Spacing.sm) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(Theme.Color.error)
                    Text(message)
                        .font(Theme.Font.caption)
                        .foregroundStyle(Theme.Color.error)
                }
                .padding(.bottom, Theme.Spacing.xs)
            }

            // Поле токена
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text("token.field_label", tableName: "Localizable")
                    .font(Theme.Font.caption)
                    .foregroundStyle(.secondary)

                SecureField(
                    String(localized: "token.field_placeholder"),
                    text: $viewModel.tokenInput
                )
                .textContentType(.password)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .font(Theme.Font.body)
                .padding(Theme.Spacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: Theme.CornerRadius.chip)
                        .fill(Color(.tertiarySystemGroupedBackground))
                )
            }

            // Підказка зі посиланням
            Link(destination: URL(string: "https://token.monobank.ua")!) {
                HStack(spacing: Theme.Spacing.xs) {
                    Image(systemName: "arrow.up.right.square")
                        .font(.caption)
                    Text("token.hint", tableName: "Localizable")
                        .font(Theme.Font.caption)
                }
                .foregroundStyle(Theme.Color.brandPrimary)
            }

            // Кнопка підключення
            Button {
                Task { await viewModel.connectToken() }
            } label: {
                Text("token.connect_button", tableName: "Localizable")
                    .font(Theme.Font.body.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Theme.Spacing.sm)
                    .foregroundStyle(.white)
                    .background(
                        RoundedRectangle(cornerRadius: Theme.CornerRadius.button)
                            .fill(viewModel.canConnect
                                  ? Theme.Color.brandPrimary
                                  : Theme.Color.brandPrimary.opacity(0.4))
                    )
            }
            .disabled(!viewModel.canConnect)
        }
        .padding(.vertical, Theme.Spacing.sm)
        .listRowBackground(Color(.secondarySystemGroupedBackground))
    }

    // MARK: - Стан: підключення

    private var connectingContent: some View {
        HStack(spacing: Theme.Spacing.md) {
            ProgressView()
                .tint(Theme.Color.brandPrimary)

            Text("token.connecting", tableName: "Localizable")
                .font(Theme.Font.body)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, Theme.Spacing.sm)
        .listRowBackground(Color(.secondarySystemGroupedBackground))
    }

    // MARK: - Стан: підключено

    private var connectedContent: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack(spacing: Theme.Spacing.sm) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(Theme.Color.success)

                VStack(alignment: .leading, spacing: 2) {
                    Text("token.connected_title", tableName: "Localizable")
                        .font(Theme.Font.body.weight(.semibold))

                    Text("token.connected_description", tableName: "Localizable")
                        .font(Theme.Font.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Button(role: .destructive) {
                viewModel.requestDisconnect()
            } label: {
                Text("token.disconnect_button", tableName: "Localizable")
                    .font(Theme.Font.body.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Theme.Spacing.sm)
                    .foregroundStyle(Theme.Color.error)
                    .background(
                        RoundedRectangle(cornerRadius: Theme.CornerRadius.button)
                            .fill(Theme.Color.error.opacity(0.1))
                    )
            }
        }
        .padding(.vertical, Theme.Spacing.sm)
        .listRowBackground(Color(.secondarySystemGroupedBackground))
    }
}

// MARK: - Preview

#Preview("Не підключено") {
    SettingsView()
        .modelContainer(for: [BankAccount.self, Transaction.self], inMemory: true)
}
