//
//  DarkTheme.swift
//  StreetBeats
//
//  Design System - Dark Theme
//

import SwiftUI
import Combine

// MARK: - Dark Theme
public struct DarkTheme: Theme {
    public let primaryColor = ColorTokens.primary
    public let secondaryColor = ColorTokens.secondary
    public let backgroundColor = ColorTokens.darkBackground
    public let surfaceColor = ColorTokens.darkSurface
    public let textPrimaryColor = Color.white
    public let textSecondaryColor = Color.white.opacity(0.7)
    public let borderColor = ColorTokens.darkBorder
    public let errorColor = ColorTokens.error
    public let successColor = ColorTokens.success
    public let warningColor = ColorTokens.warning
    
    public init() {}
}
