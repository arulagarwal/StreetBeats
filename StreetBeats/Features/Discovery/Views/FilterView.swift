//
//  FilterView.swift
//  StreetBeats
//
//  Filter options for discovering performers
//

import SwiftUI

struct FilterView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selectedGenres: Set<MusicGenre> = []
    @State private var maxDistance: Double = 5.0
    @State private var sortBy: SortOption = .distance
    
    enum SortOption: String, CaseIterable {
        case distance = "Distance"
        case popularity = "Popularity"
        case recent = "Recently Started"
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.xl) {
                    // Genre Filter
                    GenreFilterSection(selectedGenres: $selectedGenres)
                    
                    // Distance Filter
                    DistanceFilterSection(maxDistance: $maxDistance)
                    
                    // Sort Options
                    SortOptionsSection(sortBy: $sortBy)
                }
                .padding(Spacing.md)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Filter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Reset") {
                        resetFilters()
                    }
                    .foregroundColor(AppColors.primary)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Apply") {
                        applyFilters()
                        dismiss()
                    }
                    .foregroundColor(AppColors.primary)
                    .fontWeight(.semibold)
                }
            }
        }
    }
    
    private func resetFilters() {
        selectedGenres = []
        maxDistance = 5.0
        sortBy = .distance
    }
    
    private func applyFilters() {
        // TODO: Apply filters to ViewModel
        print("Applying filters: Genres: \(selectedGenres), Distance: \(maxDistance), Sort: \(sortBy)")
    }
}

// MARK: - Genre Filter Section
private struct GenreFilterSection: View {
    @Binding var selectedGenres: Set<MusicGenre>
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("Genre")
                .font(Typography.Heading.h4)
                .foregroundColor(AppColors.textPrimary)
            
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: Spacing.sm) {
                ForEach(MusicGenre.allCases, id: \.self) { genre in
                    GenreChip(
                        genre: genre,
                        isSelected: selectedGenres.contains(genre),
                        onTap: {
                            if selectedGenres.contains(genre) {
                                selectedGenres.remove(genre)
                            } else {
                                selectedGenres.insert(genre)
                            }
                        }
                    )
                }
            }
        }
        .padding(Spacing.md)
        .background(AppColors.surface)
        .cornerRadius(12)
    }
}

// MARK: - Genre Chip
private struct GenreChip: View {
    let genre: MusicGenre
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            Text(genre.rawValue)
                .font(Typography.Body.small)
                .foregroundColor(isSelected ? AppColors.textOnPrimary : AppColors.textPrimary)
                .padding(.horizontal, Spacing.md)
                .padding(.vertical, Spacing.sm)
                .background(isSelected ? AppColors.primary : AppColors.neutral100)
                .cornerRadius(20)
        }
        .buttonStyle(PlainButtonStyle())
    }
}


// MARK: - Distance Filter Section
private struct DistanceFilterSection: View {
    @Binding var maxDistance: Double
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            HStack {
                Text("Max Distance")
                    .font(Typography.Heading.h4)
                    .foregroundColor(AppColors.textPrimary)
                
                Spacer()
                
                Text("\(String(format: "%.1f", maxDistance)) mi")
                    .font(Typography.Body.medium)
                    .fontWeight(.semibold)
                    .foregroundColor(AppColors.primary)
            }
            
            Slider(value: $maxDistance, in: 0.5...20, step: 0.5)
                .accentColor(AppColors.primary)
            
            HStack {
                Text("0.5 mi")
                    .font(Typography.Caption.small)
                    .foregroundColor(AppColors.textTertiary)
                
                Spacer()
                
                Text("20 mi")
                    .font(Typography.Caption.small)
                    .foregroundColor(AppColors.textTertiary)
            }
        }
        .padding(Spacing.md)
        .background(AppColors.surface)
        .cornerRadius(12)
    }
}


// MARK: - Sort Options Section
private struct SortOptionsSection: View {
    @Binding var sortBy: FilterView.SortOption
    
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("Sort By")
                .font(Typography.Heading.h4)
                .foregroundColor(AppColors.textPrimary)
            
            VStack(spacing: 0) {
                ForEach(FilterView.SortOption.allCases, id: \.self) { option in
                    SortOptionRow(
                        option: option,
                        isSelected: sortBy == option,
                        onTap: { sortBy = option }
                    )
                    
                    if option != FilterView.SortOption.allCases.last {
                        Divider()
                            .padding(.leading, Spacing.md)
                    }
                }
            }
            .background(AppColors.surface)
            .cornerRadius(12)
        }
    }
}

// MARK: - Sort Option Row
private struct SortOptionRow: View {
    let option: FilterView.SortOption
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack {
                Text(option.rawValue)
                    .font(Typography.Body.medium)
                    .foregroundColor(AppColors.textPrimary)
                
                Spacer()
                
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundColor(AppColors.primary)
                }
            }
            .padding(Spacing.md)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Preview
#Preview {
    FilterView()
}
