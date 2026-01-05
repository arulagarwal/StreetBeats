//
//  ImagePicker.swift
//  StreetBeats
//
//  Design System - Image Picker Component (Stateless)
//

import SwiftUI
import PhotosUI

// MARK: - Main Image Picker Component (iOS 16+) - Fully Controlled
@available(iOS 16.0, *)
public struct ImagePicker: View {
    @Binding var selectedImage: UIImage?
    @Binding var pickerItem: PhotosPickerItem?
    let onImageSelected: ((UIImage) -> Void)?
    
    public init(
        selectedImage: Binding<UIImage?>,
        pickerItem: Binding<PhotosPickerItem?>,
        onImageSelected: ((UIImage) -> Void)? = nil
    ) {
        self._selectedImage = selectedImage
        self._pickerItem = pickerItem
        self.onImageSelected = onImageSelected
    }
    
    public var body: some View {
        PhotosPicker(selection: $pickerItem, matching: .images) {
            ImagePickerContent(selectedImage: selectedImage)
        }
        .onChange(of: pickerItem) { newItem in
            Task {
                if let newItem = newItem,
                   let data = try? await newItem.loadTransferable(type: Data.self),
                   let uiImage = UIImage(data: data) {
                    await MainActor.run {
                        selectedImage = uiImage
                        onImageSelected?(uiImage)
                    }
                }
            }
        }
    }
}

// MARK: - Image Picker Content View (Stateless UI)
public struct ImagePickerContent: View {
    let selectedImage: UIImage?
    
    public init(selectedImage: UIImage?) {
        self.selectedImage = selectedImage
    }
    
    public var body: some View {
        if let selectedImage = selectedImage {
            Image(uiImage: selectedImage)
                .resizable()
                .scaledToFill()
                .frame(width: 100, height: 100)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(ColorTokens.border, lineWidth: 1)
                )
        } else {
            VStack(spacing: Spacing.sm) {
                Image(systemName: "camera.fill")
                    .font(.title2)
                    .foregroundColor(ColorTokens.textSecondary)
                
                Text("Select Photo")
                    .font(Typography.Caption.large)
                    .foregroundColor(ColorTokens.textSecondary)
            }
            .frame(width: 100, height: 100)
            .background(ColorTokens.surface)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(style: StrokeStyle(lineWidth: 1, dash: [5]))
                    .foregroundColor(ColorTokens.border)
            )
            .cornerRadius(12)
        }
    }
}

// MARK: - UIKit-based Image Picker (for iOS 15 and below) - Stateless
public struct LegacyImagePicker: UIViewControllerRepresentable {
    @Binding var selectedImage: UIImage?
    @Binding var isPresented: Bool
    let sourceType: UIImagePickerController.SourceType
    let onImageSelected: ((UIImage) -> Void)?
    
    public init(
        selectedImage: Binding<UIImage?>,
        isPresented: Binding<Bool>,
        sourceType: UIImagePickerController.SourceType = .photoLibrary,
        onImageSelected: ((UIImage) -> Void)? = nil
    ) {
        self._selectedImage = selectedImage
        self._isPresented = isPresented
        self.sourceType = sourceType
        self.onImageSelected = onImageSelected
    }
    
    public func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = sourceType
        picker.delegate = context.coordinator
        return picker
    }
    
    public func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    public func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    public class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: LegacyImagePicker
        
        init(_ parent: LegacyImagePicker) {
            self.parent = parent
        }
        
        public func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.selectedImage = image
                parent.onImageSelected?(image)
            }
            parent.isPresented = false
        }
        
        public func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.isPresented = false
        }
    }
}
