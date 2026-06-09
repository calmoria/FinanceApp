// RootView.swift
// Кореневий екран застосунку з TabView на три вкладки.
// Замінює шаблонний ContentView.

import SwiftUI
import SwiftData

struct RootView: View {
    var body: some View {
        TabView {
            DashboardView()
                .tabItem {
                    Label(
                        title: { Text("tab.dashboard", tableName: "Localizable") },
                        icon: { Image(systemName: "chart.bar.fill") }
                    )
                }

            TransactionsView()
                .tabItem {
                    Label(
                        title: { Text("tab.transactions", tableName: "Localizable") },
                        icon: { Image(systemName: "list.bullet.rectangle.fill") }
                    )
                }

            SettingsView()
                .tabItem {
                    Label(
                        title: { Text("tab.settings", tableName: "Localizable") },
                        icon: { Image(systemName: "gearshape.fill") }
                    )
                }
        }
        .tint(Theme.Color.brandPrimary)
    }
}

// MARK: - Preview

#Preview {
    RootView()
        .modelContainer(for: [BankAccount.self, Transaction.self], inMemory: true)
}
