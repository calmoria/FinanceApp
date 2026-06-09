// TokenSetupViewModel.swift
// ViewModel для екрану підключення токена Monobank.
// Валідує токен через fetchClientInfo, зберігає у Keychain.

import Foundation
import SwiftData

/// Стан підключення токена.
enum TokenConnectionState {
    case disconnected
    case connecting
    case connected
    case error(String)
}

/// ViewModel для TokenSetupView.
@Observable
@MainActor
final class TokenSetupViewModel {

    // MARK: - Стан

    var tokenInput: String = ""
    var connectionState: TokenConnectionState = .disconnected
    var showDisconnectConfirmation: Bool = false

    /// Нечутливий прапорець: локальні дані не вдалося повністю очистити.
    /// Токен у будь-якому разі вже видалено з Keychain. Сирий error назовні не виходить.
    var dataDeletionFailed: Bool = false

    // MARK: - Приватні залежності

    private let keychain: KeychainService
    private let apiClient: MonobankAPIClient
    private let context: ModelContext

    // MARK: - Computed

    var isConnected: Bool {
        keychain.readToken() != nil
    }

    var canConnect: Bool {
        !tokenInput.trimmingCharacters(in: .whitespaces).isEmpty
    }

    // MARK: - Ініціалізатор

    init(context: ModelContext, keychain: KeychainService = .shared, apiClient: MonobankAPIClient = MonobankAPIClient()) {
        self.context = context
        self.keychain = keychain
        self.apiClient = apiClient
    }

    // MARK: - Публічний API

    /// Завантажує початковий стан (перевіряє наявність токена).
    func loadInitialState() {
        if keychain.readToken() != nil {
            connectionState = .connected
        } else {
            connectionState = .disconnected
        }
    }

    /// Перевіряє токен і зберігає його у Keychain.
    func connectToken() async {
        let token = tokenInput.trimmingCharacters(in: .whitespaces)
        guard !token.isEmpty else { return }

        connectionState = .connecting

        do {
            // Валідуємо токен через fetchClientInfo — якщо успішно, значить токен дійсний
            _ = try await apiClient.fetchClientInfo(token: token)

            // Зберігаємо у Keychain
            keychain.save(token: token)
            tokenInput = ""
            connectionState = .connected

        } catch {
            connectionState = .error(MonobankErrorLocalizer.localizedMessage(for: error))
        }
    }

    /// Показує діалог підтвердження видалення.
    func requestDisconnect() {
        showDisconnectConfirmation = true
    }

    /// Видаляє токен та всі локальні дані.
    func disconnectAndDeleteData() {
        dataDeletionFailed = false

        // Видаляємо токен з Keychain
        keychain.deleteToken()

        // Видаляємо всі транзакції та рахунки з SwiftData
        do {
            try context.delete(model: Transaction.self)
            try context.delete(model: BankAccount.self)
            try context.save()
        } catch {
            // Токен уже видалено. БД очистити не вдалося — повідомляємо UI
            // через нечутливий прапорець, БЕЗ розкриття сирого error.
            dataDeletionFailed = true
        }

        tokenInput = ""
        connectionState = .disconnected
    }

    /// Скидає прапорець помилки видалення даних (після показу банера).
    func dismissDataDeletionWarning() {
        dataDeletionFailed = false
    }

    /// Скидає стан помилки.
    func dismissError() {
        if case .error = connectionState {
            connectionState = .disconnected
        }
    }
}
