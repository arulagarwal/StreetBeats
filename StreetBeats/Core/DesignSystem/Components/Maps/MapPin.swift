//
//  MapPin.swift
//  StreetBeats
//
//  Design System - Map Pin Component
//

import SwiftUI
import MapKit

public struct MapPin: View {
    let performance: Performance
    let isSelected: Bool
    
    public init(performance: Performance, isSelected: Bool = false) {
        self.performance = performance
        self.isSelected = isSelected
    }
    
    public var body: some View {
        ZStack {
            // Pin Shadow
            Ellipse()
                .fill(Color.black.opacity(0.2))
                .frame(width: isSelected ? 30 : 20, height: 8)
                .offset(y: isSelected ? 20 : 15)
                .blur(radius: 3)
            
            // Pin Body
            VStack(spacing: 0) {
                ZStack {
                    Circle()
                        .fill(performance.isLive ? Color.red : ColorTokens.primary)
                        .frame(width: isSelected ? 40 : 30, height: isSelected ? 40 : 30)
                    
                    Image(systemName: "music.note")
                        .font(.system(size: isSelected ? 18 : 14))
                        .foregroundColor(.white)
                }
                
                // Pin Pointer
                Triangle()
                    .fill(performance.isLive ? Color.red : ColorTokens.primary)
                    .frame(width: isSelected ? 20 : 15, height: isSelected ? 15 : 10)
                    .rotationEffect(.degrees(180))
                    .offset(y: -2)
            }
            .scaleEffect(isSelected ? 1.2 : 1.0)
            .animation(.spring(), value: isSelected)
            
            // Live Indicator
            if performance.isLive {
                Circle()
                    .stroke(Color.red.opacity(0.5), lineWidth: 2)
                    .frame(width: isSelected ? 50 : 40, height: isSelected ? 50 : 40)
                    .scaleEffect(1.5)
                    .opacity(0.5)
                    .animation(
                        Animation.easeInOut(duration: 1.5)
                            .repeatForever(autoreverses: false),
                        value: performance.isLive
                    )
            }
        }
    }
}

// Triangle Shape
struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
