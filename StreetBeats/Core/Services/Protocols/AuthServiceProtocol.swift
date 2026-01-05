//
//  AuthServiceProtocol.swift
//  StreetBeats
//
//  Authentication service protocol for dependency injection
//  Allows switching between Mock and Firebase implementations
//

import Foundation
import Combine

/// Protocol defining authentication operations
/// Implemented by both MockAuthService and FirebaseAuthService
protocol AuthServiceProtocol: AnyObject {
    
    // MARK: - Publishers
    
    /// Publisher that emits authentication state changes
    var isAuthenticatedPublisher: AnyPublisher<Bool, Never> { get }
    
    /// Publisher that emits current user changes
    var currentUserPublisher: AnyPublisher<User?, Never> { get }
    
    // MARK: - Authentication Methods
    
    /// Sign in with email and password
    /// - Parameters:
    ///   - email: User's email address
    ///   - password: User's password
    /// - Returns: The authenticated User
    /// - Throws: AuthError if sign in fails
    func signIn(email: String, password: String) async throws -> User
    
    /// Create a new account
    /// - Parameters:
    ///   - email: User's email address
    ///   - password: User's password
    ///   - fullName: User's display name
    ///   - role: User's role (musician or listener)
    /// - Returns: The newly created User
    /// - Throws: AuthError if sign up fails
    func signUp(email: String, password: String, fullName: String, role: UserRole) async throws -> User
    
    /// Sign out the current user
    /// - Throws: AuthError if sign out fails
    func signOut() async throws
    
    /// Send password reset email
    /// - Parameter email: Email address to send reset link to
    /// - Throws: AuthError if reset fails
    func resetPassword(email: String) async throws
    
    /// Update the current user's profile
    /// - Parameter user: Updated user object
    /// - Throws: AuthError if update fails
    func updateUserProfile(_ user: User) async throws
    
    // MARK: - Dev Mode Only
    
    /// Sign in with a mock user (dev mode only)
    /// - Parameter role: The role to sign in as
    /// - Throws: AuthError.invalidCredentials in production
    func signInWithMockUser(role: UserRole) async throws
}
