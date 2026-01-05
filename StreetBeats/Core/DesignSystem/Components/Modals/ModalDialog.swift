//
//  ModalDialog.swift
//  StreetBeats
//
//  Reusable Component - Modal Dialog
//

import SwiftUI

public struct ModalDialog<Content: View>: View {
    @Binding var isPresented: Bool
    let title: String
    let content: Content
    let primaryAction: ModalAction?
    let secondaryAction: ModalAction?
    let dismissOnOverlayTap: Bool
    
    public struct ModalAction {
        let title: String
        let action: () -> Void
        
        public init(title: String, action: @escaping () -> Void) {
            self.title = title
            self.action = action
        }
    }
    
    public init(
        isPresented: Binding<Bool>,
        title: String,
        dismissOnOverlayTap: Bool = true,
        primaryAction: ModalAction? = nil,
        secondaryAction: ModalAction? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self._isPresented = isPresented
        self.title = title
        self.dismissOnOverlayTap = dismissOnOverlayTap
        self.primaryAction = primaryAction
        self.secondaryAction = secondaryAction
        self.content = content()
    }
    
    public var body: some View {
        ZStack {
            // Overlay
            Color.black.opacity(0.4)
                .ignoresSafeArea()
                .onTapGesture {
                    if dismissOnOverlayTap {
                        withAnimation {
                            isPresented = false
                        }
                    }
                }
            
            // Modal Content
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text(title)
                        .font(Typography.Heading.h4)
                        .foregroundColor(ColorTokens.textPrimary)
                    
                    Spacer()
                    
                    Button {
                        withAnimation {
                            isPresented = false
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .foregroundColor(ColorTokens.textSecondary)
                    }
                }
                .padding(Spacing.md)
                
                Divider()
                
                // Content
                content
                    .padding(Spacing.md)
                
                // Actions
                if primaryAction != nil || secondaryAction != nil {
                    Divider()
                    
                    HStack(spacing: Spacing.sm) {
                        if let secondary = secondaryAction {
                            SecondaryButton(
                                title: secondary.title,
                                action: secondary.action
                            )
                        }
                        
                        if let primary = primaryAction {
                            PrimaryButton(
                                title: primary.title,
                                action: primary.action
                            )
                        }
                    }
                    .padding(Spacing.md)
                }
            }
            .background(ColorTokens.background)
            .cornerRadius(16)
            .shadow(radius: 20)
            .padding(Spacing.lg)
            .transition(.scale.combined(with: .opacity))
        }
        .zIndex(999)
    }
}
