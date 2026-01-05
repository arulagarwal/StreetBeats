//
//  CustomTextField.swift
//  StreetBeats
//
//  Custom text field component matching the app design
//

import SwiftUI

public struct CustomTextField: View {
    @Binding var text: String
    let placeholder: String
    var icon: String? = nil
    var isSecure: Bool = false
    var keyboardType: UIKeyboardType = .default
    var textContentType: UITextContentType? = nil
    var validation: ValidationState = .none
    
    public enum ValidationState {
        case none
        case valid
        case invalid(String)
    }
    
    @State private var isSecureTextVisible = false
    
    public init(
        text: Binding<String>,
        placeholder: String,
        icon: String? = nil,
        isSecure: Bool = false,
        keyboardType: UIKeyboardType = .default,
        textContentType: UITextContentType? = nil,
        validation: ValidationState = .none
    ) {
        self._text = text
        self.placeholder = placeholder
        self.icon = icon
        self.isSecure = isSecure
        self.keyboardType = keyboardType
        self.textContentType = textContentType
        self.validation = validation
    }
    
    public var body: some View {
        HStack(spacing: Spacing.sm) {
            // Icon
            if let icon = icon {
                Image(systemName: icon)
                    .font(.body)
                    .foregroundColor(AppColors.textTertiary)
                    .frame(width: 20)
            }
            
            // Text Field
            if isSecure && !isSecureTextVisible {
                SecureField(placeholder, text: $text)
                    .font(Typography.Body.medium)
                    .foregroundColor(AppColors.textPrimary)
                    .keyboardType(keyboardType)
                    .textContentType(textContentType)
            } else {
                TextField(placeholder, text: $text)
                    .font(Typography.Body.medium)
                    .foregroundColor(AppColors.textPrimary)
                    .keyboardType(keyboardType)
                    .textContentType(textContentType)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
            }
            
            // Secure field toggle
            if isSecure {
                Button(action: { isSecureTextVisible.toggle() }) {
                    Image(systemName: isSecureTextVisible ? "eye.slash" : "eye")
                        .font(.body)
                        .foregroundColor(AppColors.textTertiary)
                }
            }
            
            // Validation indicator
            switch validation {
            case .valid:
                Image(systemName: "checkmark.circle.fill")
                    .font(.body)
                    .foregroundColor(AppColors.success)
            case .invalid(_):
                Image(systemName: "xmark.circle.fill")
                    .font(.body)
                    .foregroundColor(AppColors.error)
            case .none:
                EmptyView()
            }
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, 14)
        .background(AppColors.neutral50)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(borderColor, lineWidth: 1)
        )
        .cornerRadius(12)
    }
    
    private var borderColor: Color {
        switch validation {
        case .valid:
            return AppColors.success
        case .invalid(_):
            return AppColors.error
        case .none:
            return text.isEmpty ? AppColors.border : AppColors.primary.opacity(0.3)
        }
    }
}

#Preview {
    VStack(spacing: Spacing.md) {
        CustomTextField(
            text: .constant(""),
            placeholder: "Email",
            icon: "envelope"
        )
        
        CustomTextField(
            text: .constant(""),
            placeholder: "Password",
            icon: "lock",
            isSecure: true
        )
        
        CustomTextField(
            text: .constant("test@example.com"),
            placeholder: "Email",
            icon: "envelope",
            validation: .valid
        )
    }
    .padding()
}
