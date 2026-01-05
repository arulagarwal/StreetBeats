//
//  SkeletonView.swift
//  StreetBeats
//
//  Design System - Skeleton View Component (Fully Controlled)
//

import SwiftUI

// MARK: - Static Skeleton (no animation)
public struct StaticSkeletonView: View {
    let height: CGFloat
    let cornerRadius: CGFloat
    
    public init(height: CGFloat = 20, cornerRadius: CGFloat = 8) {
        self.height = height
        self.cornerRadius = cornerRadius
    }
    
    public var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(ColorTokens.border)
            .frame(height: height)
    }
}

// MARK: - Animated Skeleton (controlled by parent)
public struct AnimatedSkeletonView: View {
    let height: CGFloat
    let cornerRadius: CGFloat
    @Binding var animationPhase: Double  // 0.0 to 1.0, controlled by parent
    
    public init(
        height: CGFloat = 20,
        cornerRadius: CGFloat = 8,
        animationPhase: Binding<Double>
    ) {
        self.height = height
        self.cornerRadius = cornerRadius
        self._animationPhase = animationPhase
    }
    
    public var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(shimmerGradient)
            .frame(height: height)
    }
    
    private var shimmerGradient: LinearGradient {
        LinearGradient(
            gradient: Gradient(stops: [
                .init(color: ColorTokens.surface, location: 0),
                .init(color: ColorTokens.border.opacity(0.3), location: max(0, animationPhase - 0.3)),
                .init(color: ColorTokens.border, location: animationPhase),
                .init(color: ColorTokens.border.opacity(0.3), location: min(1, animationPhase + 0.3)),
                .init(color: ColorTokens.surface, location: 1)
            ]),
            startPoint: .leading,
            endPoint: .trailing
        )
    }
}

// MARK: - Default Skeleton (convenience alias)
public typealias SkeletonView = StaticSkeletonView
