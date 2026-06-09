// SpendingCategory.swift
// Перелік категорій витрат/доходів.
// titleKey — ключ локалізації у Localizable.xcstrings.
// systemImage — SF Symbol.
// color — семантичний колір з Theme.

import SwiftUI

/// Категорія транзакції. String raw value зберігається у SwiftData як `categoryRaw`.
enum SpendingCategory: String, CaseIterable, Codable {
    case groceries
    case cafe
    case transport
    case shopping
    case entertainment
    case health
    case utilities
    case transfers
    case income
    case other

    // MARK: - Локалізований заголовок

    var titleKey: LocalizedStringKey {
        LocalizedStringKey("category.\(rawValue)")
    }

    // MARK: - SF Symbol

    var systemImage: String {
        switch self {
        case .groceries:     return "cart.fill"
        case .cafe:          return "fork.knife"
        case .transport:     return "car.fill"
        case .shopping:      return "bag.fill"
        case .entertainment: return "film.fill"
        case .health:        return "cross.fill"
        case .utilities:     return "bolt.fill"
        case .transfers:     return "arrow.left.arrow.right"
        case .income:        return "arrow.down.circle.fill"
        case .other:         return "ellipsis.circle.fill"
        }
    }

    // MARK: - Колір з Theme (без хардкоду hex)

    var color: Color {
        switch self {
        case .groceries:     return Color("BrandPrimary")
        case .cafe:          return Color("BrandAccent")
        case .transport:     return Theme.Color.warning
        case .shopping:      return Color(red: 0.55, green: 0.27, blue: 0.07) // коричневий
        case .entertainment: return Color.purple
        case .health:        return Theme.Color.error
        case .utilities:     return Color.cyan
        case .transfers:     return Color.gray
        case .income:        return Theme.Color.income
        case .other:         return Color.secondary
        }
    }
}

// MARK: - Розпізнавання за raw value з fallback

extension SpendingCategory {
    /// Ініціалізує категорію зі збереженого рядка. Повертає .other якщо невідоме значення.
    init(raw: String) {
        self = SpendingCategory(rawValue: raw) ?? .other
    }
}
