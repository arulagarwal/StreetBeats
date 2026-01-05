//
//  AlertDialog.swift
//  StreetBeats
//
//  Design System - Alert Dialog Component
//

import SwiftUI

public struct AlertDialog: View {
    @Binding var isPresented: Bool
    let title: String
    let message: String
    let primaryAction: AlertAction
    let secondaryAction: AlertAction?
    let type: AlertType
    
    public struct AlertAction {
        let title: String
        let style: ActionStyle
        let action: () -> Void
        
        public enum ActionStyle {
            case primary
            case destructive
            case cancel
        }
        
        public init(title: String, style: ActionStyle = .primary, action: @escaping () -> Void) {
            self.title = title
            self.style = style
            self.action = action
        }
    }
    
    public enum AlertType {
        case info
        case warning
        case error
        case success
        
        var icon: String {
            switch self {
            case .info: return "info.circle.fill"
            case .warning: return "exclamationmark.triangle.fill"
            case .error: return "xmark.circle.fill"
            case .success: return "checkmark.circle.fill"
            }
        }
        
        var color: Color {
            switch self {
            case .info: return ColorTokens.info
            case .warning: return ColorTokens.warning
            case .error: return ColorTokens.error
            case .success: return ColorTokens.success
            }
        }
    }
    
    public init(
        isPresented: Binding<Bool>,
        title: String,
        message: String,
        type: AlertType = .info,
        primaryAction: AlertAction,
        secondaryAction: AlertAction? = nil
    ) {
        self._isPresented = isPresented
        self.title = title
        self.message = message
        self.type = type
        self.primaryAction = primaryAction
        self.secondaryAction = secondaryAction
    }
    
    public var body: some View {
        ZStack {
            // Background overlay
            Color.black.opacity(0.4)
                .ignoresSafeArea()
                .onTapGesture {
                    // Do nothing - prevent dismissal
                }
            
            // Dialog content
            VStack(spacing: Spacing.lg) {
                // Icon
                Image(systemName: type.icon)
                    .font(.largeTitle)
                    .foregroundColor(type.color)
                
                // Title
                Text(title)
                    .font(Typography.Heading.h4)
                    .foregroundColor(ColorTokens.textPrimary)
                    .multilineTextAlignment(.center)
                
                // Message
                Text(message)
                    .font(Typography.Body.medium)
                    .foregroundColor(ColorTokens.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                
                // Actions
                HStack(spacing: Spacing.sm) {
                    if let secondaryAction = secondaryAction {
                        Button(action: {
                            secondaryAction.action()
                            withAnimation {
                                isPresented = false
                            }
                        }) {
                            Text(secondaryAction.title)
                                .font(Typography.Body.medium)
                                .fontWeight(.medium)
                                .foregroundColor(ColorTokens.textSecondary)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(ColorTokens.surface)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(ColorTokens.border, lineWidth: 1)
                                )
                                .cornerRadius(12)
                        }
                    }
                    
                    Button(action: {
                        primaryAction.action()
                        withAnimation {
                            isPresented = false
                        }
                    }) {
                        Text(primaryAction.title)
                            .font(Typography.Body.medium)
                            .fontWeight(.semibold)
                            .foregroundColor(primaryAction.style == .destructive ? .white : ColorTokens.textOnPrimary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background(
                                primaryAction.style == .destructive ? ColorTokens.error : ColorTokens.primary
                            )
                            .cornerRadius(12)
                    }
                }
            }
            .padding(Spacing.lg)
            .background(ColorTokens.background)
            .cornerRadius(20)
            .shadow(radius: 20)
            .padding(.horizontal, Spacing.xl)
            .transition(.scale.combined(with: .opacity))
        }
        .zIndex(999)
    }
}
