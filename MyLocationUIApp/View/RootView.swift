//
//  RootView.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import SwiftUI
import SwiftData

struct RootView: View {
    @StateObject private var authViewModel = AuthenticationViewModel()
    @State private var hasCompletedOnboarding = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
    @State private var isLoggedIn = false
    @State private var isSkipped = false
    
    var body: some View {
        Group {
            if !hasCompletedOnboarding {
                OnboardingView(isOnboardingComplete: $hasCompletedOnboarding)
            } else if !isLoggedIn && !isSkipped {
                LoginView(isLoggedIn: $isLoggedIn, isSkipped: $isSkipped)
            } else {
                ContentView()
                    .environmentObject(authViewModel)
                    .onAppear {
                        // Sync pending locations when app appears if user is signed in
                        if authViewModel.isUserSignedIn {
                            // Sync will be handled in MyLocationsView
                        }
                    }
            }
        }
        .onAppear {
            // Check if user was previously signed in
            if authViewModel.isUserSignedIn {
                isLoggedIn = true
            } else if UserDefaults.standard.bool(forKey: "hasSkippedLogin") {
                isSkipped = true
            }
        }
        .onChange(of: authViewModel.isAuthenticated) { oldValue, newValue in
            if newValue {
                isLoggedIn = true
                isSkipped = false
            } else {
                // User logged out, return to login screen
                isLoggedIn = false
                isSkipped = false
                // Also clear the skipped login flag
                UserDefaults.standard.removeObject(forKey: "hasSkippedLogin")
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .userDidSignOut)) { _ in
            // When user signs out, reset navigation state
            isLoggedIn = false
            isSkipped = false
            UserDefaults.standard.removeObject(forKey: "hasSkippedLogin")
        }
        .onReceive(NotificationCenter.default.publisher(for: .requestSignIn)) { _ in
            // When sign in is requested, show login screen
            isLoggedIn = false
            isSkipped = false
            UserDefaults.standard.removeObject(forKey: "hasSkippedLogin")
        }
    }
}
