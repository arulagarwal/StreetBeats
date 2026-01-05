//
//  GenrePicker.swift
//  StreetBeats
//
//  Design System - Genre Picker Component
//

import SwiftUI

public struct GenrePickerView: View {
    @Binding var selectedGenre: String
    let genres: [String]
    @Environment(\.dismiss) private var dismiss
    
    public init(selectedGenre: Binding<String>, genres: [String]) {
        self._selectedGenre = selectedGenre
        self.genres = genres
    }
    
    public var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(genres, id: \.self) { genre in
                        Button(action: {
                            selectedGenre = genre
                            dismiss()
                        }) {
                            HStack {
                                Text(genre)
                                    .font(Typography.Body.medium)
                                    .foregroundColor(ColorTokens.textPrimary)
                                
                                Spacer()
                                
                                if selectedGenre == genre {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(ColorTokens.primary)
                                }
                            }
                            .padding(.horizontal, Spacing.md)
                            .padding(.vertical, Spacing.md)
                        }
                        
                        Divider()
                            .background(ColorTokens.border)
                            .padding(.leading, Spacing.md)
                    }
                }
            }
            .navigationTitle("Select Genre")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(ColorTokens.primary)
                }
            }
        }
    }
}

// MARK: - Genre Selector Button
public struct GenreSelectorButton: View {
    @Binding var selectedGenre: String
    @State private var showPicker = false
    let genres: [String]
    
    public init(selectedGenre: Binding<String>, genres: [String]) {
        self._selectedGenre = selectedGenre
        self.genres = genres
    }
    
    public var body: some View {
        Button(action: {
            showPicker.toggle()
        }) {
            HStack {
                Text(selectedGenre.isEmpty ? "Select genre" : selectedGenre)
                    .font(Typography.Body.medium)
                    .foregroundColor(selectedGenre.isEmpty ? ColorTokens.textTertiary : ColorTokens.textPrimary)
                
                Spacer()
                
                Image(systemName: "chevron.down")
                    .font(.system(size: 14))
                    .foregroundColor(ColorTokens.textSecondary)
            }
            .padding(Spacing.md)
            .background(ColorTokens.surface)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(ColorTokens.border, lineWidth: 1)
            )
        }
        .sheet(isPresented: $showPicker) {
            GenrePickerView(selectedGenre: $selectedGenre, genres: genres)
        }
    }
}

// MARK: - Preview
struct GenrePicker_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 20) {
            GenreSelectorButton(
                selectedGenre: .constant("Rock"),
                genres: ["Rock", "Jazz", "Pop", "Classical"]
            )
            
            GenreSelectorButton(
                selectedGenre: .constant(""),
                genres: ["Rock", "Jazz", "Pop", "Classical"]
            )
        }
        .padding()
    }
}
