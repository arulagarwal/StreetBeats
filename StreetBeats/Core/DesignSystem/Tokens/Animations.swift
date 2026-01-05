//
//  Animations.swift
//  StreetBeats
//
//  Design System - Animation Tokens
//

import SwiftUI
import Combine

public struct AnimationTokens {
    // MARK: - Standard Durations
    public static let durationInstant: Double = 0.1
    public static let durationFast: Double = 0.2
    public static let durationMedium: Double = 0.3
    public static let durationSlow: Double = 0.5
    public static let durationVerySlow: Double = 0.8
    
    // MARK: - Spring Animations
    public static let springSnappy = Animation.spring(response: 0.3, dampingFraction: 0.8)
    public static let springSmooth = Animation.spring(response: 0.5, dampingFraction: 0.9)
    public static let springBouncy = Animation.spring(response: 0.4, dampingFraction: 0.6)
    
    // MARK: - Easing Animations
    public static let easeInQuick = Animation.easeIn(duration: durationFast)
    public static let easeOutQuick = Animation.easeOut(duration: durationFast)
    public static let easeInOutMedium = Animation.easeInOut(duration: durationMedium)
    public static let linearSlow = Animation.linear(duration: durationSlow)
}
