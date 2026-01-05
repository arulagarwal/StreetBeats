//
//  MusicianSetupView.swift
//  StreetBeats
//
//  Musician profile setup during onboarding (screen 05_Musician_Setup)
//

import SwiftUI
import PhotosUI

struct MusicianSetupView: View {
    @StateObject private var viewModel = OnboardingViewModel()
    @State private var stageName = ""
    @State private var bio = ""
    @State private var selectedGenre = ""
    @State private var selectedImage: UIImage?
    @State private var pickerItem: PhotosPickerItem?
    @State private var isLegacyPickerPresented = false
    @State private var isCameraPresented = false
    @State private var showImageSourceSheet = false
    @State private var showGenrePicker = false
    
    // Check if camera is available on this device
    private var isCameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }
    
    let onComplete: () -> Void
    
    init(onComplete: @escaping () -> Void = {}) {
        self.onComplete = onComplete
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Header
                headerView
                
                ScrollView {
                    VStack(spacing: 32) {
                        // Title
                        VStack(spacing: 8) {
                            Text("Create Your Profile")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(AppColors.textPrimary)
                            
                            Text("Tell your audience about yourself")
                                .font(.system(size: 14))
                                .foregroundColor(AppColors.textSecondary)
                        }
                        .padding(.top, 24)
                        
                        // Photo Upload
                        photoUploadSection
                        
                        // Form Fields
                        VStack(spacing: 20) {
                            // Stage Name Field
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Stage Name")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(AppColors.textSecondary)
                                
                                TextField("Your stage name", text: $stageName)
                                    .font(.system(size: 16))
                                    .padding(16)
                                    .background(AppColors.neutral50)
                                    .cornerRadius(12)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(AppColors.neutral200, lineWidth: 1)
                                    )
                            }
                            
                            // Bio Field
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Bio")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(AppColors.textSecondary)
                                
                                ZStack(alignment: .topLeading) {
                                    TextEditor(text: $bio)
                                        .font(.system(size: 16))
                                        .padding(12)
                                        .frame(minHeight: 120)
                                        .scrollContentBackground(.hidden)
                                        .background(AppColors.neutral50)
                                        .cornerRadius(12)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12)
                                                .stroke(AppColors.neutral200, lineWidth: 1)
                                        )
                                    
                                    if bio.isEmpty {
                                        Text("Tell your story...")
                                            .font(.system(size: 16))
                                            .foregroundColor(AppColors.textTertiary)
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 20)
                                            .allowsHitTesting(false)
                                    }
                                }
                            }
                            
                            // Music Genre Picker
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Music Genre")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundColor(AppColors.textSecondary)
                                
                                Button(action: {
                                    showGenrePicker.toggle()
                                }) {
                                    HStack {
                                        Text(selectedGenre.isEmpty ? "Select genre" : selectedGenre)
                                            .font(.system(size: 16))
                                            .foregroundColor(selectedGenre.isEmpty ? AppColors.textTertiary : AppColors.textPrimary)
                                        
                                        Spacer()
                                        
                                        Image(systemName: "chevron.down")
                                            .font(.system(size: 14))
                                            .foregroundColor(AppColors.textSecondary)
                                    }
                                    .padding(16)
                                    .background(AppColors.neutral50)
                                    .cornerRadius(12)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(AppColors.neutral200, lineWidth: 1)
                                    )
                                }
                            }
                        }
                        
                        Spacer(minLength: 40)
                    }
                    .padding(.horizontal, 24)
                }
                
                // Bottom Button
                bottomButton
            }
            .background(Color.white)
            .navigationBarHidden(true)
            .sheet(isPresented: $isLegacyPickerPresented) {
                LegacyImagePicker(
                    selectedImage: $selectedImage,
                    isPresented: $isLegacyPickerPresented,
                    sourceType: .photoLibrary
                )
            }
            .sheet(isPresented: $isCameraPresented) {
                LegacyImagePicker(
                    selectedImage: $selectedImage,
                    isPresented: $isCameraPresented,
                    sourceType: .camera
                )
            }
            .sheet(isPresented: $showGenrePicker) {
                GenrePickerView(selectedGenre: $selectedGenre, genres: viewModel.musicGenres)
            }
        }
    }
}

// MARK: - View Components
extension MusicianSetupView {
    
    private var headerView: some View {
        HStack {
            Button(action: {
                // Handle back
            }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(AppColors.textPrimary)
            }
            
            Spacer()
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
    }
    
    private var photoUploadSection: some View {
        VStack(spacing: 12) {
            Button(action: {
                showImageSourceSheet = true
            }) {
                photoButton
            }
            
            Text("Add Photo")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(AppColors.primary)
        }
        .confirmationDialog("Select Photo Source", isPresented: $showImageSourceSheet, titleVisibility: .visible) {
            if isCameraAvailable {
                Button("Take Photo") {
                    isCameraPresented = true
                }
            }
            
            Button("Choose from Library") {
                isLegacyPickerPresented = true
            }
            
            Button("Cancel", role: .cancel) { }
        }
    }
    
    @ViewBuilder
    private var photoButton: some View {
        if let image = selectedImage {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 120, height: 120)
                .clipShape(Circle())
                .overlay(
                    Circle()
                        .stroke(AppColors.primary.opacity(0.3), lineWidth: 2)
                )
        } else {
            ZStack {
                Circle()
                    .stroke(AppColors.primary.opacity(0.3), lineWidth: 2)
                    .frame(width: 120, height: 120)
                    .background(
                        Circle()
                            .fill(AppColors.neutral50)
                    )
                
                Image(systemName: "camera")
                    .font(.system(size: 32))
                    .foregroundColor(AppColors.neutral400)
            }
        }
    }
    
    private var bottomButton: some View {
        VStack(spacing: 0) {
            Divider()
                .background(AppColors.neutral200)
            
            Button(action: {
                viewModel.completeProfile(
                    stageName: stageName,
                    bio: bio,
                    genre: selectedGenre,
                    image: selectedImage
                )
                onComplete()
            }) {
                Text("Complete Profile")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .background(
                        isFormValid ? AppColors.primary : AppColors.neutral300
                    )
                    .cornerRadius(16)
            }
            .disabled(!isFormValid)
            .padding(.horizontal, 24)
            .padding(.vertical, 20)
            .background(Color.white)
        }
    }
    
    private var isFormValid: Bool {
        !stageName.isEmpty && !bio.isEmpty && !selectedGenre.isEmpty
    }
}

// MARK: - Preview
struct MusicianSetupView_Previews: PreviewProvider {
    static var previews: some View {
        MusicianSetupView()
    }
}
