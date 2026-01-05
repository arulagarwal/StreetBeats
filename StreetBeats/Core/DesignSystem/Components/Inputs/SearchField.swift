//
//  SearchField.swift
//  StreetBeats
//
//  Design System - Search Field Component
//

import SwiftUI

public struct SearchField: View {
    @Binding var text: String
    let placeholder: String
    let onSearch: (() -> Void)?
    @FocusState private var isFocused: Bool
    
    public init(
        text: Binding<String>,
        placeholder: String = "Search...",
        onSearch: (() -> Void)? = nil
    ) {
        self._text = text
        self.placeholder = placeholder
        self.onSearch = onSearch
    }
    
    public var body: some View {
        HStack(spacing: Spacing.sm) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(ColorTokens.textSecondary)
                .frame(width: 20)
            
            TextField(placeholder, text: $text)
                .focused($isFocused)
                .onSubmit {
                    onSearch?()
                }
            
            if !text.isEmpty {
                Button(action: {
                    text = ""
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(ColorTokens.textSecondary)
                        .frame(width: 20)
                }
            }
        }
        .padding(Spacing.md)
        .background(ColorTokens.surface)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isFocused ? ColorTokens.primary : ColorTokens.border, lineWidth: 1)
        )
    }
}
