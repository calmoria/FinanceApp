// ContentView.swift
// Перенаправляє на RootView. Файл залишений для сумісності з Xcode-шаблоном.
// Вся логіка перенесена до UI/RootView.swift.

import SwiftUI
import SwiftData

struct ContentView: View {
    var body: some View {
        RootView()
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [BankAccount.self, Transaction.self], inMemory: true)
}
