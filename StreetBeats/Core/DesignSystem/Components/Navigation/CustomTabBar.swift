//
//  CustomTabBar.swift
//  StreetBeats
//
//  Design System - Custom Tab Bar Component
//

import SwiftUI

public struct CustomTabBar: View {
    @Binding var selectedTab: TabItem
    let items: [TabItem]
    
    public struct TabItem: Identifiable, Equatable {
        public let id = UUID()
        public let title: String
        public let icon: String
        public let selectedIcon: String
        public let tag: Int
        
        public init(title: String, icon: String, selectedIcon: String? = nil, tag: Int) {
            self.title = title
            self.icon = icon
            self.selectedIcon = selectedIcon ?? icon
            self.tag = tag
        }
    }
    
    public init(selectedTab: Binding<TabItem>, items: [TabItem]) {
        self._selectedTab = selectedTab
        self.items = items
    }
    
    public var body: some View {
        HStack(spacing: 0) {
            ForEach(items) { item in
                TabBarButton(
                    item: item,
                    isSelected: selectedTab.id == item.id,
                    action: {
                        withAnimation(.spring()) {
                            selectedTab = item
                        }
                    }
                )
            }
        }
        .padding(.horizontal, Spacing.sm)
        .padding(.vertical, Spacing.sm)
        .background(ColorTokens.surface)
        .overlay(
            Rectangle()
                .fill(ColorTokens.border)
                .frame(height: 1),
            alignment: .top
        )
    }
}

struct TabBarButton: View {
    let item: CustomTabBar.TabItem
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: Spacing.xxs) {
                Image(systemName: isSelected ? item.selectedIcon : item.icon)
                    .font(.system(size: 24))
                    .foregroundColor(isSelected ? ColorTokens.primary : ColorTokens.textTertiary)
                
                Text(item.title)
                    .font(Typography.Caption.small)
                    .foregroundColor(isSelected ? ColorTokens.primary : ColorTokens.textTertiary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.xs)
        }
        .buttonStyle(PlainButtonStyle())
    }
}
