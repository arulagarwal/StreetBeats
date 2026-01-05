//
//  EditProfileView.swift
//  StreetBeats
//
//  Edit profile screen for both performers and listeners - Connected to Firebase
//

import SwiftUI
import PhotosUI

struct EditProfileView: View {
    @StateObject private var viewModel = ProfileViewModel()
    @Environment(\.dismiss) private var dismiss
    
    @State private var name = ""
    @State private var username = ""
    @State private var bio = ""
    @State private var genre = ""
    @State private var selectedImage: UIImage?
    @State private var pickerItem: PhotosPickerItem?
    @State private var isLegacyPickerPresented = false
    @State private var isCameraPresented = false
    @State private var showImageSourceSheet = false
    @State private var showGenrePicker = false
    @State private var hasChanges = false
    @State private var isSaving = false
    @State private var isLoadingProfile = true
    @State private var imageChanged = false  // Track if image was changed by user
    
    // Check if camera is available on this device
    private var isCameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }
    
    let isPerformer: Bool
    
    init(isPerformer: Bool = false) {
        self.isPerformer = isPerformer
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Header
                headerView
                
                if isLoadingProfile {
                    Spacer()
                    VStack(spacing: 16) {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle())
                        Text("Loading profile...")
                            .font(.system(size: 14))
                            .foregroundColor(AppColors.textSecondary)
                    }
                    Spacer()
                } else {
                    ScrollView {
                        VStack(spacing: 24) {
                            // Photo Section
                            photoSection
                            
                            // Form Fields
                            formFields
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 24)
                    }
                    
                    // Save Button
                    saveButton
                }
            }
            .background(AppColors.surface)
            .navigationBarHidden(true)
            .onAppear {
                loadProfileFromFirebase()
            }
            .sheet(isPresented: $isLegacyPickerPresented) {
                LegacyImagePicker(
                    selectedImage: $selectedImage,
                    isPresented: $isLegacyPickerPresented,
                    sourceType: .photoLibrary,
                    onImageSelected: { _ in
                        hasChanges = true
                        imageChanged = true
                    }
                )
            }
            .sheet(isPresented: $isCameraPresented) {
                LegacyImagePicker(
                    selectedImage: $selectedImage,
                    isPresented: $isCameraPresented,
                    sourceType: .camera,
                    onImageSelected: { _ in
                        hasChanges = true
                        imageChanged = true
                    }
                )
            }
            .sheet(isPresented: $showGenrePicker) {
                GenrePickerView(selectedGenre: $genre, genres: viewModel.musicGenres)
            }
        }
    }
}

// MARK: - View Components
extension EditProfileView {
    
    private var headerView: some View {
        HStack {
            Button(action: { dismiss() }) {
                Text("Cancel")
                    .font(.system(size: 16))
                    .foregroundColor(AppColors.textPrimary)
            }
            
            Spacer()
            
            Text("Edit Profile")
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(AppColors.textPrimary)
            
            Spacer()
            
            // Balance the header
            Text("Cancel")
                .font(.system(size: 16))
                .foregroundColor(.clear)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(Color.white)
        .shadow(color: AppColors.shadow, radius: 1, x: 0, y: 1)
    }
    
    private var photoSection: some View {
        VStack(spacing: 12) {
            Button(action: {
                showImageSourceSheet = true
            }) {
                profileImageView
            }
            
            Text("Change Photo")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(AppColors.primary)
        }
        .confirmationDialog("Select Photo Source", isPresented: $showImageSourceSheet, titleVisibility: .visible) {
            if isCameraAvailable {
                Button("Take Photo") {
                    isCameraPresented = true
                }
            }
            
            if #available(iOS 16.0, *) {
                // For iOS 16+, we'll still use the action sheet but trigger PhotosPicker differently
                Button("Choose from Library") {
                    isLegacyPickerPresented = true
                }
            } else {
                Button("Choose from Library") {
                    isLegacyPickerPresented = true
                }
            }
            
            Button("Cancel", role: .cancel) { }
        }
    }
    
    @ViewBuilder
    private var profileImageView: some View {
        ZStack {
            Circle()
                .fill(AppColors.neutral100)
                .frame(width: 100, height: 100)
            
            if let image = selectedImage {
                // User selected a new image
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 100, height: 100)
                    .clipShape(Circle())
            } else if let currentImage = AppState.shared.currentUser?.profileImage {
                // Show existing profile image
                Image(uiImage: currentImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 100, height: 100)
                    .clipShape(Circle())
            } else {
                // Default placeholder
                Image(systemName: "person.fill")
                    .font(.system(size: 40))
                    .foregroundColor(AppColors.neutral400)
            }
            
            // Camera overlay icon
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Circle()
                        .fill(AppColors.primary)
                        .frame(width: 28, height: 28)
                        .overlay(
                            Image(systemName: "camera.fill")
                                .font(.system(size: 12))
                                .foregroundColor(.white)
                        )
                }
            }
            .frame(width: 100, height: 100)
        }
        .overlay(
            Circle()
                .stroke(AppColors.neutral200, lineWidth: 1)
        )
    }
    
    private var formFields: some View {
        VStack(spacing: 20) {
            // Name Field
            VStack(alignment: .leading, spacing: 8) {
                Text(isPerformer ? "Stage Name" : "Display Name")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(AppColors.textSecondary)
                
                TextField(isPerformer ? "Your stage name" : "Your name", text: $name)
                    .font(.system(size: 16))
                    .padding(16)
                    .background(Color.white)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(AppColors.neutral200, lineWidth: 1)
                    )
                    .onChange(of: name) { _ in hasChanges = true }
            }
            
            // Username Field (only for performers)
            if isPerformer {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Username")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(AppColors.textSecondary)
                    
                    TextField("@username", text: $username)
                        .font(.system(size: 16))
                        .padding(16)
                        .background(Color.white)
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(AppColors.neutral200, lineWidth: 1)
                        )
                        .autocapitalization(.none)
                        .onChange(of: username) { _ in hasChanges = true }
                }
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
                        .frame(minHeight: 100)
                        .scrollContentBackground(.hidden)
                        .background(Color.white)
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
                .onChange(of: bio) { _ in hasChanges = true }
                
                Text("\(bio.count)/500")
                    .font(.system(size: 12))
                    .foregroundColor(AppColors.textTertiary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            
            // Genre Field (for performers only)
            if isPerformer {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Music Genre")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(AppColors.textSecondary)
                    
                    Button(action: {
                        showGenrePicker.toggle()
                    }) {
                        HStack {
                            Text(genre.isEmpty ? "Select genre" : genre)
                                .font(.system(size: 16))
                                .foregroundColor(genre.isEmpty ? AppColors.textTertiary : AppColors.textPrimary)
                            
                            Spacer()
                            
                            Image(systemName: "chevron.down")
                                .font(.system(size: 14))
                                .foregroundColor(AppColors.textSecondary)
                        }
                        .padding(16)
                        .background(Color.white)
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(AppColors.neutral200, lineWidth: 1)
                        )
                    }
                }
            }
        }
    }
    
    private var saveButton: some View {
        VStack(spacing: 0) {
            Divider()
            
            Button(action: saveProfile) {
                HStack {
                    if isSaving {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    } else {
                        Text("Save Changes")
                            .font(.system(size: 17, weight: .semibold))
                    }
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(
                    (hasChanges && !isSaving) ? AppColors.primary : AppColors.neutral300
                )
                .cornerRadius(16)
            }
            .disabled(!hasChanges || isSaving)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(Color.white)
        }
    }
    
    // MARK: - Methods
    private func loadProfileFromFirebase() {
        isLoadingProfile = true
        
        guard let currentUser = AppState.shared.currentUser else {
            print("[EditProfileView] No current user found")
            isLoadingProfile = false
            return
        }
        
        print("[EditProfileView] Loading profile for: \(currentUser.displayName)")
        
        // Pre-fill all available data
        if isPerformer {
            name = currentUser.stageName ?? currentUser.displayName
            username = currentUser.stageName ?? ""
            bio = currentUser.bio ?? ""
            genre = currentUser.genre?.rawValue ?? ""
        } else {
            name = currentUser.displayName
            username = currentUser.displayName.lowercased().replacingOccurrences(of: " ", with: "")
            bio = currentUser.bio ?? ""
        }
        
        // Don't set selectedImage here - we show current image from AppState
        // selectedImage is only set when user picks a new image
        // This allows us to track if user actually changed the image
        
        isLoadingProfile = false
        hasChanges = false  // Reset changes flag after loading
        imageChanged = false
    }
    
    private func saveProfile() {
        isSaving = true
        
        // Only pass the image if user actually changed it
        let imageToSave: UIImage? = imageChanged ? selectedImage : nil
        
        viewModel.updateProfile(
            name: name,
            username: isPerformer ? username : name,
            bio: bio,
            genre: isPerformer ? genre : nil,
            image: imageToSave
        )
        
        // Wait for the save to complete (check viewModel.isLoading)
        // Use a polling approach since we can't easily observe the published property here
        Task {
            // Wait up to 5 seconds for save to complete
            var attempts = 0
            while viewModel.isLoading && attempts < 50 {
                try? await Task.sleep(nanoseconds: 100_000_000) // 0.1 seconds
                attempts += 1
            }
            
            await MainActor.run {
                isSaving = false
                dismiss()
            }
        }
    }
}

// MARK: - Preview
struct EditProfileView_Previews: PreviewProvider {
    static var previews: some View {
        EditProfileView(isPerformer: true)
    }
}
