//
//  Typography.swift
//  StreetBeats
//
//  Design System - Typography Tokens
//

import SwiftUI

public struct Typography {
    // MARK: - Headings
    public struct Heading {
        public static let h1 = Font.system(size: 34, weight: .bold, design: .default)
        public static let h2 = Font.system(size: 28, weight: .bold, design: .default)
        public static let h3 = Font.system(size: 22, weight: .semibold, design: .default)
        public static let h4 = Font.system(size: 20, weight: .semibold, design: .default)
        public static let h5 = Font.system(size: 17, weight: .semibold, design: .default)
    }
    
    // MARK: - Body Text
    public struct Body {
        public static let large = Font.system(size: 17, weight: .regular)
        public static let medium = Font.system(size: 15, weight: .regular)
        public static let small = Font.system(size: 13, weight: .regular)
    }
    
    // MARK: - Caption Text
    public struct Caption {
        public static let large = Font.system(size: 12, weight: .regular)
        public static let small = Font.system(size: 11, weight: .regular)
    }
}
