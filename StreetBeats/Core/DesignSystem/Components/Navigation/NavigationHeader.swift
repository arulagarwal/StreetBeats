//
//  NavigationHeader.swift
//  StreetBeats
//
//  Navigation Component - Navigation Header
//

import SwiftUI

public struct NavigationHeader: View {
    let title: String
    let showBackButton: Bool
    let backAction: (() -> Void)?
    let rightButton: AnyView?
    
    public init(
        title: String,
        showBackButton: Bool = false,
        backAction: (() -> Void)? = nil,
        rightButton: AnyView? = nil
    ) {
        self.title = title
        self.showBackButton = showBackButton
        self.backAction = backAction
        self.rightButton = rightButton
    }
    
    public var body: some View {
        HStack {
            if showBackButton {
                Button(action: backAction ?? {}) {
                    Image(systemName: "chevron.left")
                        .foregroundColor(AppColors.primary)
                }
            }
            
            Text(title)
                .font(Typography.Heading.h4)
                .foregroundColor(AppColors.textPrimary)
            
            Spacer()
            
            if let rightButton = rightButton {
                rightButton
            }
        }
        .padding(Spacing.md)
        .background(AppColors.background)
    }
}
