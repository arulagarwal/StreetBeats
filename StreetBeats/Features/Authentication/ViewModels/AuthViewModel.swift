//
//  AuthViewModel.swift
//  StreetBeats
//
//  Authentication view model - uses Firebase Authentication
//

import SwiftUI
import Combine

@MainActor
class AuthViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var isAuthenticated = false
    @Published var currentUser: User?
    @Published var selectedRole: UserRole?
    @Published var isLoading = false
    @Published var showError = false
    @Published var errorMessage = ""
    
    // MARK: - Login Form Fields
    @Published var loginEmail = ""
    @Published var loginPassword = ""
    
    // MARK: - Sign Up Form Fields
    @Published var signUpFullName = ""
    @Published var signUpEmail = ""
    @Published var signUpPassword = ""
    @Published var signUpConfirmPassword = ""
    @Published var signUpRole: UserRole = .listener
    
    // MARK: - Services
    private let authService = ServiceContainer.shared.authService
    private let firestoreService = ServiceContainer.shared.firestoreService
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Initialization
    
    init() {
        setupAuthStateListener()
    }
    
    private func setupAuthStateListener() {
        // Listen to authentication state changes
        authService.currentUserPublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] user in
                self?.currentUser = user
                self?.isAuthenticated = user != nil
                self?.selectedRole = user?.role
                
                // Update global state
                AppState.shared.currentUser = user
                NavigationCoordinator.shared.isAuthenticated = user != nil
                NavigationCoordinator.shared.currentUserRole = user?.role
                
                if user != nil {
                    NavigationCoordinator.shared.currentFlow = .main
                }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Authentication Methods
    
    func login() async {
        showError = false
        errorMessage = ""
        
        guard !loginEmail.isEmpty, !loginPassword.isEmpty else {
            errorMessage = "Please enter both email and password"
            showError = true
            return
        }
        
        isLoading = true
        
        do {
            let user = try await authService.signIn(email: loginEmail, password: loginPassword)
            
            await MainActor.run {
                self.currentUser = user
                self.selectedRole = user.role
                self.isAuthenticated = true
                
                AppState.shared.currentUser = user
                NavigationCoordinator.shared.currentUserRole = user.role
                NavigationCoordinator.shared.isAuthenticated = true
                NavigationCoordinator.shared.currentFlow = .main
            }
        } catch let error as AuthError {
            errorMessage = error.localizedDescription
            showError = true
        } catch {
            errorMessage = "An unexpected error occurred. Please try again."
            showError = true
        }
        
        isLoading = false
    }
    
    func signUp() async {
        showError = false
        errorMessage = ""
        
        // Validate inputs
        guard !signUpFullName.isEmpty else {
            errorMessage = "Please enter your full name"
            showError = true
            return
        }
        
        guard !signUpEmail.isEmpty else {
            errorMessage = "Please enter your email"
            showError = true
            return
        }
        
        guard isValidEmail(signUpEmail) else {
            errorMessage = "Please enter a valid email"
            showError = true
            return
        }
        
        guard !signUpPassword.isEmpty, signUpPassword.count >= 6 else {
            errorMessage = "Password must be at least 6 characters"
            showError = true
            return
        }
        
        guard signUpPassword == signUpConfirmPassword else {
            errorMessage = "Passwords do not match"
            showError = true
            return
        }
        
        isLoading = true
        
        do {
            let user = try await authService.signUp(
                email: signUpEmail,
                password: signUpPassword,
                fullName: signUpFullName,
                role: signUpRole
            )
            
            await MainActor.run {
                self.currentUser = user
                self.selectedRole = user.role
                self.isAuthenticated = true
                
                AppState.shared.currentUser = user
                NavigationCoordinator.shared.currentUserRole = user.role
                NavigationCoordinator.shared.isAuthenticated = true
                NavigationCoordinator.shared.currentFlow = .main
            }
        } catch let error as AuthError {
            errorMessage = error.localizedDescription
            showError = true
        } catch {
            errorMessage = "An unexpected error occurred. Please try again."
            showError = true
        }
        
        isLoading = false
    }
    
    func selectRole(_ role: UserRole) async {
        guard var user = currentUser else { return }
        
        isLoading = true
        
        do {
            // Update user role in Firestore
            try await firestoreService.updateUserFields(userId: user.id, fields: ["role": role.rawValue])
            
            user.role = role
            
            await MainActor.run {
                self.currentUser = user
                self.selectedRole = role
                self.isAuthenticated = true
                
                AppState.shared.currentUser = user
                NavigationCoordinator.shared.currentUserRole = role
                NavigationCoordinator.shared.isAuthenticated = true
                NavigationCoordinator.shared.currentFlow = .main
            }
        } catch {
            errorMessage = "Failed to update role. Please try again."
            showError = true
        }
        
        isLoading = false
    }
    
    func resetPassword(email: String) async {
        showError = false
        errorMessage = ""
        
        guard !email.isEmpty else {
            errorMessage = "Please enter your email"
            showError = true
            return
        }
        
        guard isValidEmail(email) else {
            errorMessage = "Please enter a valid email"
            showError = true
            return
        }
        
        isLoading = true
        
        do {
            try await authService.resetPassword(email: email)
            AppState.shared.showSuccess("Password reset email sent to \(email)")
        } catch let error as AuthError {
            errorMessage = error.localizedDescription
            showError = true
        } catch {
            errorMessage = "Failed to send reset email. Please try again."
            showError = true
        }
        
        isLoading = false
    }
    
    func signOut() {
        Task {
            do {
                try await authService.signOut()
                
                await MainActor.run {
                    self.isAuthenticated = false
                    self.currentUser = nil
                    self.selectedRole = nil
                    
                    // Clear form fields
                    self.loginEmail = ""
                    self.loginPassword = ""
                    self.signUpFullName = ""
                    self.signUpEmail = ""
                    self.signUpPassword = ""
                    self.signUpConfirmPassword = ""
                    
                    // Update global state
                    AppState.shared.currentUser = nil
                    NavigationCoordinator.shared.currentUserRole = nil
                    NavigationCoordinator.shared.isAuthenticated = false
                    NavigationCoordinator.shared.currentFlow = .authentication
                    NavigationCoordinator.shared.navigationPath = NavigationPath()
                    NavigationCoordinator.shared.resetTabToHome()
                }
            } catch {
                print("[AuthViewModel] Sign out error: \(error.localizedDescription)")
            }
        }
    }
    
    func clearError() {
        showError = false
        errorMessage = ""
    }
    
    // MARK: - Helper Methods
    
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPred = NSPredicate(format:"SELF MATCHES %@", emailRegEx)
        return emailPred.evaluate(with: email)
    }
}
