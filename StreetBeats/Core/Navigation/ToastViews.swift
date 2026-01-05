//
//  ToastViews.swift
//  StreetBeats
//
//  Toast views for error and success messages
//

import SwiftUI

struct ErrorToastView: View {
    let error: AppError
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: iconForErrorType(error.type))
                .foregroundColor(.white)
                .font(.title3)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(error.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                
                Text(error.message)
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.9))
                    .lineLimit(2)
            }
            
            Spacer()
        }
        .padding()
        .background(Color.red.gradient)
        .cornerRadius(12)
        .shadow(radius: 4)
        .padding(.horizontal)
        .padding(.bottom, 20)
    }
    
    private func iconForErrorType(_ type: AppError.ErrorType) -> String {
        switch type {
        case .network: return "wifi.slash"
        case .authentication: return "person.crop.circle.badge.exclamationmark"
        case .payment: return "creditcard.trianglebadge.exclamationmark"
        case .location: return "location.slash"
        case .validation: return "exclamationmark.triangle"
        case .general: return "xmark.circle"
        }
    }
}

struct SuccessToastView: View {
    let message: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.white)
                .font(.title3)
            
            Text(message)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white)
            
            Spacer()
        }
        .padding()
        .background(Color.green.gradient)
        .cornerRadius(12)
        .shadow(radius: 4)
        .padding(.horizontal)
        .padding(.bottom, 20)
    }
}