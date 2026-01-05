//
//  LiveIndicator.swift
//  StreetBeats
//
//  Live indicator component for active performances
//

import SwiftUI

struct LiveIndicator: View {
    @State private var isAnimating = false
    let size: Size
    
    enum Size {
        case small, medium, large
        
        var dimension: CGFloat {
            switch self {
            case .small: return 8
            case .medium: return 12
            case .large: return 16
            }
        }
    }
    
    init(size: Size = .medium) {
        self.size = size
    }
    
    var body: some View {
        HStack(spacing: Spacing.xs) {
            // Wrap in fixed frame to prevent layout shift during animation
            ZStack {
                Circle()
                    .fill(Color.red)
                    .frame(width: size.dimension, height: size.dimension)
                    .scaleEffect(isAnimating ? 1.2 : 1.0)
                    .opacity(isAnimating ? 0.6 : 1.0)
                    .animation(
                        Animation.easeInOut(duration: 1.0)
                            .repeatForever(autoreverses: true),
                        value: isAnimating
                    )
            }
            .frame(width: size.dimension * 1.2, height: size.dimension * 1.2)
            
            if size != .small {
                Text("LIVE")
                    .font(Typography.Caption.small)
                    .fontWeight(.bold)
                    .foregroundColor(.red)
            }
        }
        .onAppear {
            isAnimating = true
        }
    }
}
