//
//  TipAmountButton.swift
//  StreetBeats
//
//  Tip amount selection button matching the Send Tip screen design
//

import SwiftUI

struct TipAmountButton: View {
    let amount: Double?
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    init(amount: Double, isSelected: Bool = false, action: @escaping () -> Void) {
        self.amount = amount
        self.title = String(format: "$%.0f", amount)
        self.isSelected = isSelected
        self.action = action
    }
    
    init(title: String, isSelected: Bool = false, action: @escaping () -> Void) {
        self.amount = nil
        self.title = title
        self.isSelected = isSelected
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Typography.Body.large)
                .fontWeight(.semibold)
                .foregroundColor(isSelected ? .white : AppColors.primary)
                .frame(width: 90, height: 44)
                .background(isSelected ? AppColors.primary : Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppColors.primary, lineWidth: isSelected ? 0 : 2)
                )
                .cornerRadius(12)
        }
    }
}
