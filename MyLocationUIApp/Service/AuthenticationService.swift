//
//  AuthenticationService.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import Foundation
import FirebaseAuth
import Combine

@MainActor
class AuthenticationViewModel: ObservableObject {
    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var currentUser: User?
    
    private var authStateListener: AuthStateDidChangeListenerHandle?
    
    init() {
        // Listen to auth state changes
        authStateListener = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                self?.currentUser = user
                self?.isAuthenticated = user != nil
            }
        }
        
        // Check if user is already signed in
        if let user = Auth.auth().currentUser {
            self.currentUser = user
            self.isAuthenticated = true
        }
    }
    
    deinit {
        if let listener = authStateListener {
            Auth.auth().removeStateDidChangeListener(listener)
        }
    }
    
    func signIn(email: String, password: String) {
        isLoading = true
        errorMessage = nil
        
        Auth.auth().signIn(withEmail: email, password: password) { [weak self] result, error in
            Task { @MainActor in
                self?.isLoading = false
                if let error = error {
                    self?.errorMessage = error.localizedDescription
                } else if result != nil {
                    let wasNotAuthenticated = !(self?.isAuthenticated ?? true)
                    self?.isAuthenticated = true
                    self?.currentUser = result?.user
                    // Post notification when user signs in
                    if wasNotAuthenticated {
                        NotificationCenter.default.post(name: .userDidSignIn, object: nil)
                    }
                }
            }
        }
    }
    
    func signUp(email: String, password: String) {
        isLoading = true
        errorMessage = nil
        
        Auth.auth().createUser(withEmail: email, password: password) { [weak self] result, error in
            Task { @MainActor in
                self?.isLoading = false
                if let error = error {
                    self?.errorMessage = error.localizedDescription
                } else if result != nil {
                    let wasNotAuthenticated = !(self?.isAuthenticated ?? true) 
                    self?.isAuthenticated = true
                    self?.currentUser = result?.user
                    // Post notification when user signs up
                    if wasNotAuthenticated {
                        NotificationCenter.default.post(name: .userDidSignIn, object: nil)
                    }
                }
            }
        }
    }
    
    func signOut() {
        do {
            try Auth.auth().signOut()
            isAuthenticated = false
            currentUser = nil
            UserDefaults.standard.removeObject(forKey: "hasSkippedLogin")
            
            // Post notification to clear user-specific data
            NotificationCenter.default.post(name: .userDidSignOut, object: nil)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    var isUserSignedIn: Bool {
        return Auth.auth().currentUser != nil
    }
    
    var userId: String? {
        return Auth.auth().currentUser?.uid
    }
    
    func resetPassword(email: String) {
        isLoading = true
        errorMessage = nil
        
        Auth.auth().sendPasswordReset(withEmail: email) { [weak self] error in
            Task { @MainActor in
                self?.isLoading = false
                if let error = error {
                    self?.errorMessage = error.localizedDescription
                } else {
                    // Success - password reset email sent
                    self?.errorMessage = nil
                }
            }
        }
    }
    
    func changePassword(currentPassword: String, newPassword: String) {
        isLoading = true
        errorMessage = nil
        
        guard let user = Auth.auth().currentUser,
              let email = user.email else {
            errorMessage = "No user signed in"
            isLoading = false
            return
        }
        
        // Re-authenticate user first
        let credential = EmailAuthProvider.credential(withEmail: email, password: currentPassword)
        
        user.reauthenticate(with: credential) { [weak self] result, error in
            if let error = error {
                Task { @MainActor in
                    self?.isLoading = false
                    self?.errorMessage = error.localizedDescription
                }
                return
            }
            
            // Update password
            user.updatePassword(to: newPassword) { error in
                Task { @MainActor in
                    self?.isLoading = false
                    if let error = error {
                        self?.errorMessage = error.localizedDescription
                    } else {
                        // Success - password updated
                        self?.errorMessage = nil
                    }
                }
            }
        }
    }
}
