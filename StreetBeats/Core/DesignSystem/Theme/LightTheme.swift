//
//  LightTheme.swift
//  StreetBeats
//
//  Design System - Light Theme
//

import SwiftUI
import Combine

// MARK: - Light Theme
public struct LightTheme: Theme {
    public let primaryColor = ColorTokens.primary
    public let secondaryColor = ColorTokens.secondary
    public let backgroundColor = ColorTokens.background
    public let surfaceColor = ColorTokens.surface
    public let textPrimaryColor = ColorTokens.textPrimary
    public let textSecondaryColor = ColorTokens.textSecondary
    public let borderColor = ColorTokens.border
    public let errorColor = ColorTokens.error
    public let successColor = ColorTokens.success
    public let warningColor = ColorTokens.warning
    
    public init() {}
}
