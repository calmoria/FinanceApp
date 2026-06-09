// ErrorBanner.swift
// Переиспользуваний банер помилки з кнопкою «Спробувати знову».

import SwiftUI

/// Банер для відображення повідомлення про помилку.
struct ErrorBanner: View {
    let message: String
    var retryTitle: LocalizedStringKey = "transactions.retry_button"
    var onRetry: (() -> Void)?
    var onDismiss: (() -> Void)?

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.sm) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Theme.Color.error)
                .font(.callout)

            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text(message)
                    .font(Theme.Font.caption)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)

                if let onRetry {
                    Button(retryTitle) { onRetry() }
                        .font(Theme.Font.caption.weight(.semibold))
                        .foregroundStyle(Theme.Color.brandPrimary)
                }
            }

            Spacer(minLength: 0)

            if let onDismiss {
                Button {
                    onDismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(Theme.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: Theme.CornerRadius.chip)
                .fill(Theme.Color.error.opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.CornerRadius.chip)
                        .stroke(Theme.Color.error.opacity(0.25), lineWidth: 1)
                )
        )
        .padding(.horizontal, Theme.Spacing.md)
    }
}

/// Банер попередження (hold-транзакції тощо).
struct WarningBanner: View {
    let message: String
    var onDismiss: (() -> Void)?

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Spacing.sm) {
            Image(systemName: "info.circle.fill")
                .foregroundStyle(Theme.Color.warning)
                .font(.callout)

            Text(message)
                .font(Theme.Font.caption)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)

            if let onDismiss {
                Button {
                    onDismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(Theme.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: Theme.CornerRadius.chip)
                .fill(Theme.Color.warning.opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.CornerRadius.chip)
                        .stroke(Theme.Color.warning.opacity(0.25), lineWidth: 1)
                )
        )
        .padding(.horizontal, Theme.Spacing.md)
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.md) {
        ErrorBanner(
            message: "Помилка мережі. Перевірте підключення до інтернету.",
            onRetry: {},
            onDismiss: {}
        )
        WarningBanner(
            message: "2 транзакції у стані очікування — вони можуть змінитись або скасуватись.",
            onDismiss: {}
        )
    }
    .padding(.vertical)
    .background(Color(.systemGroupedBackground))
}
