//
//  FirebaseAuthService.swift
//  StreetBeats
//
//  Firebase authentication service with Firestore integration
//

import Foundation
import Combine
import FirebaseAuth
import FirebaseFirestore

@MainActor
class FirebaseAuthService: AuthServiceProtocol {
    
    // MARK: - Properties
    private let auth = Auth.auth()
    private let firestoreService = FirestoreService.shared
    
    private let isAuthenticatedSubject = CurrentValueSubject<Bool, Never>(false)
    private let currentUserSubject = CurrentValueSubject<User?, Never>(nil)
    
    private var authStateListener: AuthStateDidChangeListenerHandle?
    private var userListener: ListenerRegistration?
    
    var isAuthenticatedPublisher: AnyPublisher<Bool, Never> {
        isAuthenticatedSubject.eraseToAnyPublisher()
    }
    
    var currentUserPublisher: AnyPublisher<User?, Never> {
        currentUserSubject.eraseToAnyPublisher()
    }
    
    var currentUser: User? {
        currentUserSubject.value
    }
    
    var isAuthenticated: Bool {
        isAuthenticatedSubject.value
    }
    
    // MARK: - Initialization
    init() {
        setupAuthStateListener()
    }
    
    deinit {
        if let listener = authStateListener {
            auth.removeStateDidChangeListener(listener)
        }
        userListener?.remove()
    }
    
    // MARK: - Auth State Listener
    private func setupAuthStateListener() {
        authStateListener = auth.addStateDidChangeListener { [weak self] _, firebaseUser in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                
                if let firebaseUser = firebaseUser {
                    // User is signed in - fetch their profile from Firestore
                    await self.handleUserSignedIn(firebaseUser: firebaseUser)
                } else {
                    // User is signed out
                    self.handleUserSignedOut()
                }
            }
        }
    }
    
    private func handleUserSignedIn(firebaseUser: FirebaseAuth.User) async {
        // Remove existing listener
        userListener?.remove()
        
        // Set up real-time listener for user document
        userListener = firestoreService.listenToUser(id: firebaseUser.uid) { [weak self] user in
            guard let self = self else { return }
            
            if let user = user {
                self.currentUserSubject.send(user)
                self.isAuthenticatedSubject.send(true)
            } else {
                // User document doesn't exist yet (might be mid-signup)
                // Don't sign out, just wait
            }
        }
        
        // Also do an immediate fetch
        if let user = try? await firestoreService.getUser(id: firebaseUser.uid) {
            currentUserSubject.send(user)
            isAuthenticatedSubject.send(true)
        }
    }
    
    private func handleUserSignedOut() {
        userListener?.remove()
        userListener = nil
        currentUserSubject.send(nil)
        isAuthenticatedSubject.send(false)
    }

    
    // MARK: - AuthServiceProtocol Implementation
    
    func signIn(email: String, password: String) async throws -> User {
        do {
            print("[FirebaseAuthService] Attempting sign in for: \(email)")
            let result = try await auth.signIn(withEmail: email, password: password)
            print("[FirebaseAuthService] Firebase Auth successful, UID: \(result.user.uid)")
            
            // Fetch user from Firestore
            print("[FirebaseAuthService] Fetching user document from Firestore...")
            guard let user = try await firestoreService.getUser(id: result.user.uid) else {
                print("[FirebaseAuthService] ERROR: User document not found in Firestore for UID: \(result.user.uid)")
                throw AuthError.userNotFound
            }
            
            print("[FirebaseAuthService] User document found: \(user.displayName), role: \(user.role.rawValue)")
            currentUserSubject.send(user)
            isAuthenticatedSubject.send(true)
            
            return user
        } catch let error as NSError {
            print("[FirebaseAuthService] Sign in error: \(error.localizedDescription)")
            print("[FirebaseAuthService] Error code: \(error.code)")
            print("[FirebaseAuthService] Error domain: \(error.domain)")
            throw mapFirebaseError(error)
        }
    }
    
    func signUp(email: String, password: String, fullName: String, role: UserRole) async throws -> User {
        do {
            // Create Firebase Auth user
            let result = try await auth.createUser(withEmail: email, password: password)
            
            // Create user document in Firestore
            let newUser = User(
                id: result.user.uid,
                email: email,
                displayName: fullName,
                role: role,
                createdAt: Date(),
                updatedAt: Date(),
                totalEarnings: role == .musician ? 0 : nil,
                followerCount: role == .musician ? 0 : nil,
                following: role == .listener ? [] : nil
            )
            
            try await firestoreService.createUser(newUser)
            
            currentUserSubject.send(newUser)
            isAuthenticatedSubject.send(true)
            
            return newUser
        } catch let error as NSError {
            throw mapFirebaseError(error)
        }
    }
    
    func signOut() async throws {
        do {
            try auth.signOut()
            handleUserSignedOut()
        } catch let error as NSError {
            throw mapFirebaseError(error)
        }
    }
    
    func resetPassword(email: String) async throws {
        do {
            try await auth.sendPasswordReset(withEmail: email)
        } catch let error as NSError {
            throw mapFirebaseError(error)
        }
    }
    
    func updateUserProfile(_ user: User) async throws {
        do {
            try await firestoreService.updateUser(user)
            currentUserSubject.send(user)
        } catch {
            throw AuthError.networkError
        }
    }
    
    func signInWithMockUser(role: UserRole) async throws {
        // Not supported in Firebase mode - throw appropriate error
        throw AuthError.invalidCredentials
    }
    
    // MARK: - Additional Methods
    
    /// Delete the current user account
    func deleteAccount() async throws {
        guard let firebaseUser = auth.currentUser else {
            throw AuthError.userNotFound
        }
        
        let userId = firebaseUser.uid
        
        // Delete Firestore user document first
        // Note: You might want to also delete related data (tips, performances, follows)
        
        // Delete Firebase Auth user
        try await firebaseUser.delete()
        
        handleUserSignedOut()
    }
    
    /// Update email address
    func updateEmail(to newEmail: String) async throws {
        guard let firebaseUser = auth.currentUser else {
            throw AuthError.userNotFound
        }
        
        do {
            try await firebaseUser.sendEmailVerification(beforeUpdatingEmail: newEmail)
        } catch let error as NSError {
            throw mapFirebaseError(error)
        }
    }
    
    /// Update password
    func updatePassword(to newPassword: String) async throws {
        guard let firebaseUser = auth.currentUser else {
            throw AuthError.userNotFound
        }
        
        do {
            try await firebaseUser.updatePassword(to: newPassword)
        } catch let error as NSError {
            throw mapFirebaseError(error)
        }
    }
    
    /// Re-authenticate user (required before sensitive operations)
    func reauthenticate(email: String, password: String) async throws {
        guard let firebaseUser = auth.currentUser else {
            throw AuthError.userNotFound
        }
        
        let credential = EmailAuthProvider.credential(withEmail: email, password: password)
        
        do {
            try await firebaseUser.reauthenticate(with: credential)
        } catch let error as NSError {
            throw mapFirebaseError(error)
        }
    }

    
    // MARK: - Error Mapping
    
    private func mapFirebaseError(_ error: NSError) -> AuthError {
        print("[FirebaseAuthService] Mapping error - Code: \(error.code), Domain: \(error.domain), Description: \(error.localizedDescription)")
        
        // Handle specific error codes directly for cases that might not map to AuthErrorCode enum
        // Error code 17004 = invalidCredential (wrong password or invalid credentials)
        // Error code 17009 = wrongPassword
        // Error code 17011 = userNotFound
        switch error.code {
        case 17004: // invalidCredential - wrong email/password combination
            return .invalidCredentials
        case 17009: // wrongPassword
            return .invalidCredentials
        case 17008: // invalidEmail
            return .invalidEmail
        case 17011: // userNotFound
            return .userNotFound
        case 17007: // emailAlreadyInUse
            return .emailAlreadyInUse
        case 17026: // weakPassword
            return .weakPassword
        case 17020: // networkError
            return .networkError
        case 17010: // tooManyRequests
            return .tooManyRequests
        case 17005: // userDisabled
            return .userDisabled
        case 17014: // requiresRecentLogin
            return .requiresRecentLogin
        default:
            // Try using AuthErrorCode enum as fallback
            if let errorCode = AuthErrorCode(rawValue: error.code) {
                switch errorCode {
                case .invalidEmail:
                    return .invalidEmail
                case .wrongPassword:
                    return .invalidCredentials
                case .userNotFound:
                    return .userNotFound
                case .emailAlreadyInUse:
                    return .emailAlreadyInUse
                case .weakPassword:
                    return .weakPassword
                case .networkError:
                    return .networkError
                case .tooManyRequests:
                    return .tooManyRequests
                case .userDisabled:
                    return .userDisabled
                case .requiresRecentLogin:
                    return .requiresRecentLogin
                case .invalidCredential:
                    return .invalidCredentials
                default:
                    print("[FirebaseAuthService] Unhandled AuthErrorCode: \(errorCode), returning unknown")
                    return .unknown
                }
            }
            
            print("[FirebaseAuthService] Unknown error code: \(error.code), returning unknown")
            return .unknown
        }
    }
}

// MARK: - Auth Error Types
enum AuthError: LocalizedError {
    case invalidEmail
    case invalidCredentials
    case userNotFound
    case emailAlreadyInUse
    case weakPassword
    case networkError
    case tooManyRequests
    case userDisabled
    case requiresRecentLogin
    case unknown
    
    var errorDescription: String? {
        switch self {
        case .invalidEmail:
            return "Please enter a valid email address."
        case .invalidCredentials:
            return "Invalid email or password. Please try again."
        case .userNotFound:
            return "No account found with this email."
        case .emailAlreadyInUse:
            return "An account with this email already exists."
        case .weakPassword:
            return "Password must be at least 6 characters."
        case .networkError:
            return "Network error. Please check your connection."
        case .tooManyRequests:
            return "Too many attempts. Please try again later."
        case .userDisabled:
            return "This account has been disabled."
        case .requiresRecentLogin:
            return "Please sign in again to continue."
        case .unknown:
            return "An unexpected error occurred. Please try again."
        }
    }
}
