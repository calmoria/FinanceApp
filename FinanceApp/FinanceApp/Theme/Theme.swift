// Theme.swift
// Централізована палітра кольорів та семантичні кольори застосунку.
// Використовуй Theme.Color.* замість хардкодованих hex-значень.

import SwiftUI

enum Theme {

    // MARK: - Базові кольори з Asset Catalog

    enum Color {
        /// Основний фірмовий синій (#102A4C у світлій темі)
        static let brandPrimary = SwiftUI.Color("BrandPrimary")

        /// Акцентний рожевий (#F7C9D9 у світлій темі)
        static let brandAccent = SwiftUI.Color("BrandAccent")

        // MARK: Стани
        static let success = SwiftUI.Color("SuccessColor")
        static let error   = SwiftUI.Color("ErrorColor")
        static let warning = SwiftUI.Color("WarningColor")

        // MARK: Семантичні кольори для транзакцій
        /// Витрата — відтінок помилки (червоний)
        static let expense = error

        /// Дохід — відтінок успіху (зелений)
        static let income  = success
    }

    // MARK: - Типографіка (розширюється за потреби)

    enum Font {
        static let largeTitle  = SwiftUI.Font.largeTitle.weight(.bold)
        static let title       = SwiftUI.Font.title2.weight(.semibold)
        static let body        = SwiftUI.Font.body
        static let caption     = SwiftUI.Font.caption
        static let monospaced  = SwiftUI.Font.system(.body, design: .monospaced)
    }

    // MARK: - Відступи

    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 16
        static let lg: CGFloat = 24
        static let xl: CGFloat = 32
    }

    // MARK: - Радіус заокруглення

    enum CornerRadius {
        static let card: CGFloat  = 16
        static let chip: CGFloat  = 8
        static let button: CGFloat = 12
    }
}
