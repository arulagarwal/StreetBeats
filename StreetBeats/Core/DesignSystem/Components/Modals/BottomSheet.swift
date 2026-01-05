//
//  BottomSheet.swift
//  StreetBeats
//
//  Design System - Bottom Sheet Component
//

import SwiftUI

public struct BottomSheet<Content: View>: View {
    @Binding var isPresented: Bool
    let content: Content
    let detents: [PresentationDetent]
    
    public init(
        isPresented: Binding<Bool>,
        detents: [PresentationDetent] = [.medium, .large],
        @ViewBuilder content: () -> Content
    ) {
        self._isPresented = isPresented
        self.detents = detents
        self.content = content()
    }
    
    public var body: some View {
        if #available(iOS 16.0, *) {
            content
                .presentationDetents(Set(detents))
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(24)
        } else {
            // Fallback for older iOS versions
            VStack(spacing: 0) {
                // Drag Handle
                Capsule()
                    .fill(ColorTokens.neutral300)
                    .frame(width: 36, height: 5)
                    .padding(.top, Spacing.sm)
                
                // Content
                content
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(ColorTokens.surface)
            .cornerRadius(24, corners: [.topLeft, .topRight])
        }
    }
}

// Corner radius extension for specific corners
extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners
    
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}
