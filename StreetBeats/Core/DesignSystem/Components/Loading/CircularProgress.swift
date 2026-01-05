//
//  CircularProgress.swift
//  StreetBeats
//
//  Design System - Circular Progress Component
//

import SwiftUI

public struct CircularProgress: View {
    let value: Double
    let total: Double
    let size: CGFloat
    let lineWidth: CGFloat
    let showLabel: Bool
    let backgroundColor: Color
    let foregroundColor: Color
    
    public init(
        value: Double,
        total: Double = 1.0,
        size: CGFloat = 60,
        lineWidth: CGFloat = 4,
        showLabel: Bool = true,
        backgroundColor: Color = ColorTokens.neutral200,
        foregroundColor: Color = ColorTokens.primary
    ) {
        self.value = value
        self.total = total
        self.size = size
        self.lineWidth = lineWidth
        self.showLabel = showLabel
        self.backgroundColor = backgroundColor
        self.foregroundColor = foregroundColor
    }
    
    private var progress: Double {
        guard total > 0 else { return 0 }
        return min(max(value / total, 0), 1)
    }
    
    public var body: some View {
        ZStack {
            // Background Circle
            Circle()
                .stroke(backgroundColor, lineWidth: lineWidth)
                .frame(width: size, height: size)
            
            // Progress Circle
            Circle()
                .trim(from: 0, to: CGFloat(progress))
                .stroke(
                    foregroundColor,
                    style: StrokeStyle(
                        lineWidth: lineWidth,
                        lineCap: .round
                    )
                )
                .frame(width: size, height: size)
                .rotationEffect(.degrees(-90))
                .animation(.spring(), value: progress)
            
            // Label
            if showLabel {
                Text("\(Int(progress * 100))%")
                    .font(Typography.Body.small)
                    .foregroundColor(ColorTokens.textPrimary)
            }
        }
    }
}
