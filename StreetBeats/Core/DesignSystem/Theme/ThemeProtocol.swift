//
//  ThemeProtocol.swift
//  StreetBeats
//
//  Design System - Theme Protocol
//

import SwiftUI
import Combine

// MARK: - Theme Protocol
public protocol Theme {
    var primaryColor: Color { get }
    var secondaryColor: Color { get }
    var backgroundColor: Color { get }
    var surfaceColor: Color { get }
    var textPrimaryColor: Color { get }
    var textSecondaryColor: Color { get }
    var borderColor: Color { get }
    var errorColor: Color { get }
    var successColor: Color { get }
    var warningColor: Color { get }
}
