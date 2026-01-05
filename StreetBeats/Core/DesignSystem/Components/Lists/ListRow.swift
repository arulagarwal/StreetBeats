//
//  ListRow.swift
//  StreetBeats
//
//  Lists Component - List Row
//

import SwiftUI

public struct ListRow<Content: View>: View {
    let content: Content
    let action: (() -> Void)?
    
    public init(
        action: (() -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.action = action
        self.content = content()
    }
    
    public var body: some View {
        Button(action: action ?? {}) {
            HStack {
                content
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(AppColors.textTertiary)
            }
            .padding(Spacing.md)
            .background(AppColors.surface)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(action == nil)
    }
}
