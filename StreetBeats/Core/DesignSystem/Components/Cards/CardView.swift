//
//  CardView.swift
//  StreetBeats
//
//  Base card component wrapper
//

import SwiftUI

public struct CardView<Content: View>: View {
    let content: Content
    let padding: CGFloat
    
    public init(padding: CGFloat = Spacing.md, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }
    
    public var body: some View {
        content
            .padding(padding)
            .background(Color.white)
            .cornerRadius(12)
            .shadow(color: AppColors.shadow.opacity(0.1), radius: 8, x: 0, y: 2)
    }
}

#Preview {
    CardView {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Card Title")
                .font(Typography.Heading.h5)
            Text("Card content goes here")
                .font(Typography.Body.medium)
        }
    }
    .padding()
}
