// CategoryBadge.swift
// Переиспользуемий значок категорії — іконка + колір.

import SwiftUI

/// Кружечок з іконкою категорії витрат.
struct CategoryBadge: View {
    let category: SpendingCategory
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            Circle()
                .fill(category.color.opacity(0.18))
                .frame(width: size, height: size)

            Image(systemName: category.systemImage)
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(category.color)
        }
    }
}

#Preview {
    HStack(spacing: 12) {
        ForEach(SpendingCategory.allCases, id: \.rawValue) { category in
            CategoryBadge(category: category)
        }
    }
    .padding()
}
