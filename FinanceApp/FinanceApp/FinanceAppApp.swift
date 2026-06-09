// FinanceAppApp.swift
// Точка входу застосунку.
// ModelContainer налаштований для BankAccount та Transaction.

import SwiftUI
import SwiftData

@main
struct FinanceAppApp: App {

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            BankAccount.self,
            Transaction.self,
        ])
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )
        do {
            let container = try ModelContainer(for: schema, configurations: [modelConfiguration])
            // Безпека: чутливі фінансові дані шифруються в спокої.
            // Файл стора недоступний для читання, доки пристрій не розблокували
            // хоча б раз після перезавантаження — рівень захисту співпадає з токеном у Keychain.
            applyFileProtection(to: modelConfiguration.url)
            return container
        } catch {
            fatalError("Не вдалося створити ModelContainer: \(error)")
        }
    }()

    /// Виставляє клас захисту файлу SwiftData-стора та його sidecar-файлам (-wal, -shm).
    /// `.completeUntilFirstUserAuthentication` — дані зашифровані до першого розблокування пристрою.
    private static func applyFileProtection(to storeURL: URL) {
        let fileManager = FileManager.default
        let attributes: [FileAttributeKey: Any] = [
            .protectionKey: FileProtectionType.completeUntilFirstUserAuthentication
        ]
        // Основний файл та журнальні sidecar-файли SQLite (можуть ще не існувати — ігноруємо помилки).
        for suffix in ["", "-wal", "-shm"] {
            let path = storeURL.path + suffix
            guard fileManager.fileExists(atPath: path) else { continue }
            try? fileManager.setAttributes(attributes, ofItemAtPath: path)
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}
