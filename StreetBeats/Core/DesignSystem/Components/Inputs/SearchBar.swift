//
//  SearchBar.swift
//  StreetBeats
//
//  Search bar component matching the discovery screen design
//

import SwiftUI

struct SearchBar: View {
    @Binding var text: String
    let placeholder: String
    let showLocationIcon: Bool
    let onSearch: (() -> Void)?
    
    init(
        text: Binding<String>,
        placeholder: String = "Search",
        showLocationIcon: Bool = false,
        onSearch: (() -> Void)? = nil
    ) {
        self._text = text
        self.placeholder = placeholder
        self.showLocationIcon = showLocationIcon
        self.onSearch = onSearch
    }
    
    var body: some View {
        HStack(spacing: Spacing.sm) {
            if showLocationIcon {
                Image(systemName: "location.fill")
                    .font(.body)
                    .foregroundColor(AppColors.primary)
            }
            
            Image(systemName: "magnifyingglass")
                .font(.body)
                .foregroundColor(AppColors.textTertiary)
            
            TextField(placeholder, text: $text)
                .font(Typography.Body.medium)
                .foregroundColor(AppColors.textPrimary)
                .onSubmit {
                    onSearch?()
                }
            
            if !text.isEmpty {
                Button(action: { text = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.body)
                        .foregroundColor(AppColors.textTertiary)
                }
            }
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.sm)
        .background(AppColors.neutral100)
        .cornerRadius(12)
    }
}
