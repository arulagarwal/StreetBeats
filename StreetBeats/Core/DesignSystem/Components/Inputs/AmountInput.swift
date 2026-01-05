//
//  AmountInput.swift
//  StreetBeats
//
//  Design System - Amount Input Component
//

import SwiftUI
import Combine

public struct AmountInput: View {
    @Binding var amount: Double?
    let placeholder: String
    let currency: String
    
    public init(
        amount: Binding<Double?>,
        placeholder: String = "Enter amount",
        currency: String = "$"
    ) {
        self._amount = amount
        self.placeholder = placeholder
        self.currency = currency
    }
    
    // Computed property for text binding
    private var textBinding: Binding<String> {
        Binding<String>(
            get: {
                if let amount = amount {
                    return String(format: "%.2f", amount)
                } else {
                    return ""
                }
            },
            set: { newValue in
                // Filter to only allow numbers and decimal point
                let filtered = newValue.filter { $0.isNumber || $0 == "." }
                
                // Ensure only one decimal point
                let parts = filtered.split(separator: ".")
                let cleanedValue: String
                if parts.count > 2 {
                    cleanedValue = String(parts[0]) + "." + String(parts[1])
                } else {
                    cleanedValue = filtered
                }
                
                // Update binding
                if let value = Double(cleanedValue) {
                    amount = value
                } else if cleanedValue.isEmpty {
                    amount = nil
                }
            }
        )
    }
    
    public var body: some View {
        HStack(spacing: Spacing.sm) {
            Text(currency)
                .font(Typography.Body.large)
                .foregroundColor(ColorTokens.textPrimary)
            
            TextField(placeholder, text: textBinding)
                .keyboardType(.decimalPad)
        }
        .padding(Spacing.md)
        .background(ColorTokens.surface)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(ColorTokens.border, lineWidth: 1)
        )
    }
}
