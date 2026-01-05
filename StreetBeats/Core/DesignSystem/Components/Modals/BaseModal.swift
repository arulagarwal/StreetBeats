//
//  BaseModal.swift
//  StreetBeats
//
//  Modal Component - Base Modal
//

import SwiftUI

public struct BaseModal<Content: View>: View {
    @Binding var isPresented: Bool
    let title: String
    let content: Content
    
    public init(
        isPresented: Binding<Bool>,
        title: String,
        @ViewBuilder content: () -> Content
    ) {
        self._isPresented = isPresented
        self.title = title
        self.content = content()
    }
    
    public var body: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()
                .onTapGesture {
                    isPresented = false
                }
            
            VStack(spacing: 0) {
                HStack {
                    Text(title)
                        .font(Typography.Heading.h4)
                    Spacer()
                    Button {
                        isPresented = false
                    } label: {
                        Image(systemName: "xmark")
                            .foregroundColor(AppColors.textSecondary)
                    }
                }
                .padding(Spacing.md)
                
                Divider()
                
                content
                    .padding(Spacing.md)
            }
            .background(AppColors.background)
            .cornerRadius(16)
            .padding(Spacing.lg)
        }
    }
}
