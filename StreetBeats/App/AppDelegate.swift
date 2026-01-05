//
//  AppDelegate.swift
//  StreetBeats
//
//  App delegate for handling app lifecycle events
//

import UIKit
import FirebaseCore
import FirebaseFirestore
import FirebaseAuth
import StripePaymentSheet

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        // Configure Firebase
        FirebaseApp.configure()
        
        // Configure Firestore settings IMMEDIATELY after FirebaseApp.configure()
        // This must happen before ANY Firestore operations
        configureFirestore()
        
        // Configure Stripe with test publishable key
        StripeAPI.defaultPublishableKey = Config.Keys.stripePublishableKey
        print("Stripe configured with key: \(Config.Keys.stripePublishableKey.prefix(20))...")
        
        // Test Firebase connection in debug mode
        #if DEBUG
        testFirebaseConnection()
        #endif
        
        return true
    }
    
    // MARK: - Firestore Configuration
    private func configureFirestore() {
        let db = Firestore.firestore()
        let settings = FirestoreSettings()
        settings.cacheSettings = PersistentCacheSettings(sizeBytes: 100 * 1024 * 1024 as NSNumber) // 100 MB cache
        db.settings = settings
        print("Firestore configured with 100MB cache")
    }
    
    // MARK: - Firebase Connection Test
    #if DEBUG
    private func testFirebaseConnection() {
        Task {
            print("Testing Firebase connection...")
            
            // Test Firestore
            do {
                let db = Firestore.firestore()
                let snapshot = try await db.collection("users").limit(to: 1).getDocuments()
                print("Firestore connected! Found \(snapshot.documents.count) user(s)")
            } catch {
                print("Firestore error: \(error.localizedDescription)")
            }
            
            // Test Auth
            if let currentUser = Auth.auth().currentUser {
                print("Firebase Auth: User signed in - \(currentUser.email ?? "no email")")
            } else {
                print("Firebase Auth: No user signed in (this is expected if not logged in)")
            }
            
            print("Firebase connection test complete!")
        }
    }
    #endif
    
    // MARK: - Push Notifications
    func application(_ application: UIApplication,
                     didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        // Handle push notification registration
        let tokenString = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
        print("APNs Token: \(tokenString)")
    }
    
    func application(_ application: UIApplication,
                     didFailToRegisterForRemoteNotificationsWithError error: Error) {
        // Handle push notification registration failure
        print("Failed to register for remote notifications: \(error)")
    }
}
