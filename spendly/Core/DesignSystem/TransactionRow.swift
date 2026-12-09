import SwiftUI

/// Reusable row showing a transaction with icon, description and signed amount.
struct TransactionRow: View {
    let transaction: Transaction
    let currencyFormatter: CurrencyFormatter

    var body: some View {
        HStack(spacing: Theme.spacingM) {
            icon
            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.descriptionText)
                    .font(.body.weight(.medium))
                    .lineLimit(1)
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: Theme.spacingS)
            Text(currencyFormatter.string(from: transaction.signedAmount))
                .font(.body.weight(.semibold).monospacedDigit())
                .foregroundStyle(transaction.type == .income ? Theme.income : Theme.expense)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(transaction.descriptionText), \(subtitle), \(currencyFormatter.string(from: transaction.signedAmount))")
        .accessibilityIdentifier("transaction-row")
    }

    private var icon: some View {
        ZStack {
            Circle()
                .fill((transaction.category?.color ?? Color.secondary).opacity(0.15))
            Image(systemName: transaction.category?.symbolName ?? "questionmark.circle.fill")
                .font(.subheadline)
                .foregroundStyle(transaction.category?.color ?? Color.secondary)
        }
        .frame(width: 38, height: 38)
    }

    private var subtitle: String {
        var parts: [String] = []
        if let category = transaction.category {
            parts.append(category.name)
        }
        parts.append(transaction.date.formatted(date: .abbreviated, time: .omitted))
        return parts.joined(separator: " • ")
    }
}