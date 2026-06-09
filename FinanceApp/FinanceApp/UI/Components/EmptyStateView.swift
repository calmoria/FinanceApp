// EmptyStateView.swift
// Переиспользуваний вигляд порожнього стану.

import SwiftUI

/// Вигляд порожнього стану з іконкою, заголовком та підказкою.
struct EmptyStateView: View {
    let systemImage: String
    let title: LocalizedStringKey
    let hint: LocalizedStringKey

    var body: some View {
        VStack(spacing: Theme.Spacing.md) {
            Image(systemName: systemImage)
                .font(.system(size: 56))
                .foregroundStyle(Theme.Color.brandPrimary.opacity(0.5))

            VStack(spacing: Theme.Spacing.sm) {
                Text(title)
                    .font(Theme.Font.title)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)

                Text(hint)
                    .font(Theme.Font.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Theme.Spacing.xl)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
    }
}

#Preview {
    EmptyStateView(
        systemImage: "list.bullet.rectangle.fill",
        title: "transactions.empty_title",
        hint: "transactions.empty_hint"
    )
}
