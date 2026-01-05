//
//  ToastView.swift
//  StreetBeats
//
//  Feedback Component - Toast Notification
//

import SwiftUI

public struct ToastView: View {
    let message: String
    let type: ToastType
    
    public enum ToastType {
        case success, error, warning, info
        
        var color: Color {
            switch self {
            case .success: return AppColors.success
            case .error: return AppColors.error
            case .warning: return AppColors.warning
            case .info: return AppColors.info
            }
        }
        
        var icon: String {
            switch self {
            case .success: return "checkmark.circle.fill"
            case .error: return "xmark.circle.fill"
            case .warning: return "exclamationmark.triangle.fill"
            case .info: return "info.circle.fill"
            }
        }
    }
    
    public init(message: String, type: ToastType = .info) {
        self.message = message
        self.type = type
    }
    
    public var body: some View {
        HStack(spacing: Spacing.sm) {
            Image(systemName: type.icon)
                .foregroundColor(type.color)
            
            Text(message)
                .font(Typography.Body.medium)
                .foregroundColor(AppColors.textPrimary)
            
            Spacer()
        }
        .padding(Spacing.md)
        .background(AppColors.surface)
        .cornerRadius(12)
        .shadow(radius: 4)
    }
}
