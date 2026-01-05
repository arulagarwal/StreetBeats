//
//  IconButton.swift
//  StreetBeats
//
//  Design System - Icon Button Component
//

import SwiftUI

public struct IconButton: View {
    let icon: String
    let action: () -> Void
    let size: ButtonSize
    let style: ButtonStyle
    let isDisabled: Bool
    
    public enum ButtonSize {
        case small, medium, large
        
        var dimension: CGFloat {
            switch self {
            case .small: return 32
            case .medium: return 44
            case .large: return 56
            }
        }
        
        var iconSize: CGFloat {
            switch self {
            case .small: return 16
            case .medium: return 20
            case .large: return 24
            }
        }
    }
    
    public enum ButtonStyle {
        case primary, secondary, ghost
    }
    
    public init(
        icon: String,
        size: ButtonSize = .medium,
        style: ButtonStyle = .primary,
        isDisabled: Bool = false,
        action: @escaping () -> Void
    ) {
        self.icon = icon
        self.size = size
        self.style = style
        self.isDisabled = isDisabled
        self.action = action
    }
    
    public var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: size.iconSize))
                .foregroundColor(foregroundColor)
                .frame(width: size.dimension, height: size.dimension)
                .background(backgroundColor)
                .cornerRadius(size.dimension / 2)
                .overlay(
                    style == .ghost ? 
                    Circle().stroke(ColorTokens.border, lineWidth: 1) : nil
                )
        }
        .disabled(isDisabled)
    }
    
    private var backgroundColor: Color {
        if isDisabled { return ColorTokens.neutral200 }
        switch style {
        case .primary:
            return ColorTokens.primary
        case .secondary:
            return ColorTokens.secondary.opacity(0.1)
        case .ghost:
            return .clear
        }
    }
    
    private var foregroundColor: Color {
        if isDisabled { return ColorTokens.textTertiary }
        switch style {
        case .primary:
            return .white
        case .secondary, .ghost:
            return ColorTokens.primary
        }
    }
}
