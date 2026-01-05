//
//  Colors.swift
//  StreetBeats
//
//  Design System - Main Colors
//

import SwiftUI

public struct AppColors {
    // MARK: - Primary Colors
    public static let primary = Color.fromHex("#0EA5E9")        // Sky Blue
    public static let primaryLight = Color.fromHex("#38BDF8")   
    public static let primaryDark = Color.fromHex("#0284C7")
    
    // MARK: - Secondary Colors  
    public static let secondary = Color.fromHex("#8B5CF6")      // Purple
    public static let secondaryLight = Color.fromHex("#A78BFA")
    public static let secondaryDark = Color.fromHex("#7C3AED")
    
    // MARK: - Semantic Colors
    public static let success = Color.fromHex("#10B981")        // Green
    public static let warning = Color.fromHex("#F59E0B")        // Amber
    public static let error = Color.fromHex("#EF4444")          // Red
    public static let info = Color.fromHex("#3B82F6")           // Blue
    
    // MARK: - Neutral Colors
    public static let background = Color.fromHex("#FFFFFF")
    public static let surface = Color.fromHex("#F9FAFB")
    public static let border = Color.fromHex("#E5E7EB")
    public static let textPrimary = Color.fromHex("#111827")
    public static let textSecondary = Color.fromHex("#6B7280")
    public static let textTertiary = Color.fromHex("#9CA3AF")
    public static let textOnPrimary = Color.white
    
    // MARK: - Neutral Scale
    public static let neutral50 = Color.fromHex("#F9FAFB")
    public static let neutral100 = Color.fromHex("#F3F4F6")
    public static let neutral200 = Color.fromHex("#E5E7EB")
    public static let neutral300 = Color.fromHex("#D1D5DB")
    public static let neutral400 = Color.fromHex("#9CA3AF")
    public static let neutral500 = Color.fromHex("#6B7280")
    public static let neutral600 = Color.fromHex("#4B5563")
    public static let neutral700 = Color.fromHex("#374151")
    public static let neutral800 = Color.fromHex("#1F2937")
    public static let neutral900 = Color.fromHex("#111827")
    
    // MARK: - Dark Mode
    public static let darkBackground = Color.fromHex("#111827")
    public static let darkSurface = Color.fromHex("#1F2937")
    
    // MARK: - Effects
    public static let shadow = Color.black.opacity(0.1)
    public static let darkBorder = Color.fromHex("#374151")
}

// Keep ColorTokens as alias for backward compatibility
public typealias ColorTokens = AppColors
