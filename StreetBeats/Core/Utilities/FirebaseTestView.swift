//
//  FirebaseTestView.swift
//  StreetBeats
//
//  Temporary test view for verifying Firebase integration
//  DELETE THIS FILE after testing is complete
//

import SwiftUI
import FirebaseAuth
import FirebaseFirestore
import PhotosUI

#if DEBUG
struct FirebaseTestView: View {
    @State private var email = ""
    @State private var password = ""
    @State private var displayName = ""
    @State private var statusMessage = "Ready to test"
    @State private var isLoading = false
    @State private var currentUser: FirebaseAuth.User?
    @State private var selectedImage: UIImage?
    @State private var showImagePicker = false
    @State private var selectedPhotoItem: PhotosPickerItem?
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Status Section
                    statusSection
                    
                    // Input Section
                    inputSection
                    
                    // Auth Actions
                    authSection
                    
                    // Firestore Actions
                    firestoreSection
                    
                    // Image Upload Section
                    imageSection
                    
                    if isLoading {
                        ProgressView()
                    }
                }
                .padding()
            }
            .navigationTitle("Firebase Test")
            .onAppear {
                currentUser = Auth.auth().currentUser
                if currentUser != nil {
                    statusMessage = "Already signed in"
                }
            }
        }
    }
    
    // MARK: - View Sections
    
    private var statusSection: some View {
        GroupBox("Status") {
            Text(statusMessage)
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            if let user = currentUser {
                VStack(alignment: .leading, spacing: 4) {
                    Text("UID: \(user.uid)")
                    Text("Email: \(user.email ?? "N/A")")
                }
                .font(.caption2)
                .foregroundColor(.green)
            }
        }
    }
    
    private var inputSection: some View {
        GroupBox("Credentials") {
            TextField("Email", text: $email)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .textContentType(.emailAddress)
                .autocapitalization(.none)
            
            SecureField("Password", text: $password)
                .textFieldStyle(RoundedBorderTextFieldStyle())
            
            TextField("Display Name (for signup)", text: $displayName)
                .textFieldStyle(RoundedBorderTextFieldStyle())
        }
    }
    
    private var authSection: some View {
        GroupBox("Authentication Tests") {
            VStack(spacing: 12) {
                Button("Sign Up (Musician)") {
                    Task { await testSignUp(role: "musician") }
                }
                .buttonStyle(.borderedProminent)
                .disabled(isLoading)
                
                Button("Sign Up (Listener)") {
                    Task { await testSignUp(role: "listener") }
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .disabled(isLoading)
                
                Button("Sign In") {
                    Task { await testSignIn() }
                }
                .buttonStyle(.bordered)
                .disabled(isLoading)
                
                Button("Sign Out") {
                    Task { await testSignOut() }
                }
                .buttonStyle(.bordered)
                .tint(.red)
                .disabled(isLoading)
            }
        }
    }
    
    private var firestoreSection: some View {
        GroupBox("Firestore Tests") {
            VStack(spacing: 12) {
                Button("Read Users Collection") {
                    Task { await testReadUsers() }
                }
                .buttonStyle(.bordered)
                .disabled(isLoading)
                
                Button("Read Live Performances") {
                    Task { await testReadPerformances() }
                }
                .buttonStyle(.bordered)
                .disabled(isLoading)
                
                Button("Create Test Performance") {
                    Task { await testCreatePerformance() }
                }
                .buttonStyle(.bordered)
                .tint(.orange)
                .disabled(isLoading || currentUser == nil)
            }
        }
    }
    
    private var imageSection: some View {
        GroupBox("Profile Image Test (Base64)") {
            VStack(spacing: 12) {
                // Show selected image
                if let image = selectedImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 100)
                        .clipShape(Circle())
                }
                
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Label("Select Image", systemImage: "photo")
                }
                .onChange(of: selectedPhotoItem) { newItem in
                    Task {
                        if let data = try? await newItem?.loadTransferable(type: Data.self),
                           let image = UIImage(data: data) {
                            selectedImage = image
                        }
                    }
                }
                
                Button("Upload Profile Image") {
                    Task { await testUploadImage() }
                }
                .buttonStyle(.borderedProminent)
                .tint(.purple)
                .disabled(isLoading || currentUser == nil || selectedImage == nil)
                
                Button("Load Profile Image") {
                    Task { await testLoadImage() }
                }
                .buttonStyle(.bordered)
                .disabled(isLoading || currentUser == nil)
            }
        }
    }
    
    // MARK: - Test Functions
    
    private func testSignUp(role: String) async {
        guard !email.isEmpty, !password.isEmpty, !displayName.isEmpty else {
            statusMessage = "Error: Please fill all fields"
            return
        }
        
        isLoading = true
        statusMessage = "Creating account..."
        
        do {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)
            
            let db = Firestore.firestore()
            var userData: [String: Any] = [
                "email": email,
                "displayName": displayName,
                "role": role,
                "createdAt": Timestamp(date: Date()),
                "updatedAt": Timestamp(date: Date())
            ]
            
            if role == "musician" {
                userData["totalEarnings"] = 0
                userData["followerCount"] = 0
            } else {
                userData["following"] = [String]()
            }
            
            try await db.collection("users").document(result.user.uid).setData(userData)
            
            currentUser = result.user
            statusMessage = "Success: Account created! UID: \(result.user.uid)"
        } catch {
            statusMessage = "Error: Sign up failed: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    private func testSignIn() async {
        guard !email.isEmpty, !password.isEmpty else {
            statusMessage = "Error: Please enter email and password"
            return
        }
        
        isLoading = true
        statusMessage = "Signing in..."
        
        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            currentUser = result.user
            statusMessage = "Success: Signed in! UID: \(result.user.uid)"
        } catch {
            statusMessage = "Error: Sign in failed: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    private func testSignOut() async {
        isLoading = true
        
        do {
            try Auth.auth().signOut()
            currentUser = nil
            selectedImage = nil
            statusMessage = "Success: Signed out successfully"
        } catch {
            statusMessage = "Error: Sign out failed: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    private func testReadUsers() async {
        isLoading = true
        statusMessage = "Reading users..."
        
        do {
            let db = Firestore.firestore()
            let snapshot = try await db.collection("users").limit(to: 10).getDocuments()
            
            var users: [String] = []
            for doc in snapshot.documents {
                let data = doc.data()
                let name = data["displayName"] as? String ?? "Unknown"
                let role = data["role"] as? String ?? "Unknown"
                let hasImage = data["profileImageBase64"] != nil ? "(img)" : ""
                users.append("\(name) (\(role)) \(hasImage)")
            }
            
            statusMessage = "Success: Found \(snapshot.documents.count) users:\n" + users.joined(separator: "\n")
        } catch {
            statusMessage = "Error: Read failed: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    private func testReadPerformances() async {
        isLoading = true
        statusMessage = "Reading performances..."
        
        do {
            let db = Firestore.firestore()
            let snapshot = try await db.collection("performances")
                .whereField("isLive", isEqualTo: true)
                .getDocuments()
            
            var performances: [String] = []
            for doc in snapshot.documents {
                let data = doc.data()
                let title = data["title"] as? String ?? "Unknown"
                let performer = data["performerName"] as? String ?? "Unknown"
                performances.append("\(title) by \(performer)")
            }
            
            if performances.isEmpty {
                statusMessage = "Success: No live performances found"
            } else {
                statusMessage = "Success: Found \(performances.count) live:\n" + performances.joined(separator: "\n")
            }
        } catch {
            statusMessage = "Error: Read failed: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    private func testCreatePerformance() async {
        guard let user = currentUser else {
            statusMessage = "Error: Must be signed in"
            return
        }
        
        isLoading = true
        statusMessage = "Creating performance..."
        
        do {
            let db = Firestore.firestore()
            
            let userDoc = try await db.collection("users").document(user.uid).getDocument()
            let role = userDoc.data()?["role"] as? String ?? ""
            
            guard role == "musician" else {
                statusMessage = "Error: Only musicians can create performances"
                isLoading = false
                return
            }
            
            let performerName = userDoc.data()?["displayName"] as? String ?? "Unknown"
            
            let docRef = try await db.collection("performances").addDocument(data: [
                "performerId": user.uid,
                "performerName": performerName,
                "title": "Test Performance \(Int.random(in: 100...999))",
                "description": "Test performance",
                "genre": "Rock",
                "location": GeoPoint(latitude: 42.3601, longitude: -71.0589),
                "address": "Boston Common, Boston, MA",
                "startTime": Timestamp(date: Date()),
                "isLive": true,
                "viewerCount": 0,
                "totalTips": 0,
                "createdAt": Timestamp(date: Date()),
                "updatedAt": Timestamp(date: Date())
            ])
            
            statusMessage = "Success: Performance created!\nID: \(docRef.documentID)"
        } catch {
            statusMessage = "Error: Create failed: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    private func testUploadImage() async {
        guard let user = currentUser, let image = selectedImage else {
            statusMessage = "Error: Must be signed in with image selected"
            return
        }
        
        isLoading = true
        statusMessage = "Compressing and uploading image..."
        
        do {
            // Compress and encode image
            guard let base64String = ImageHelper.compressAndEncode(image: image, maxSizeKB: 500) else {
                statusMessage = "Error: Failed to compress image"
                isLoading = false
                return
            }
            
            let sizeKB = ImageHelper.sizeInKB(base64String: base64String)
            
            // Upload to Firestore
            let db = Firestore.firestore()
            try await db.collection("users").document(user.uid).updateData([
                "profileImageBase64": base64String,
                "updatedAt": Timestamp(date: Date())
            ])
            
            statusMessage = "Success: Image uploaded!\nSize: \(String(format: "%.1f", sizeKB)) KB"
        } catch {
            statusMessage = "Error: Upload failed: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
    
    private func testLoadImage() async {
        guard let user = currentUser else {
            statusMessage = "Error: Must be signed in"
            return
        }
        
        isLoading = true
        statusMessage = "Loading profile image..."
        
        do {
            let db = Firestore.firestore()
            let doc = try await db.collection("users").document(user.uid).getDocument()
            
            guard let base64String = doc.data()?["profileImageBase64"] as? String else {
                statusMessage = "Info: No profile image found"
                isLoading = false
                return
            }
            
            guard let image = ImageHelper.decode(base64String: base64String) else {
                statusMessage = "Error: Failed to decode image"
                isLoading = false
                return
            }
            
            selectedImage = image
            let sizeKB = ImageHelper.sizeInKB(base64String: base64String)
            statusMessage = "Success: Image loaded!\nSize: \(String(format: "%.1f", sizeKB)) KB"
        } catch {
            statusMessage = "Error: Load failed: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
}

#Preview {
    FirebaseTestView()
}
#endif
