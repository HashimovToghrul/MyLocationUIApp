//
//  SettingsView.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import SwiftUI
import CoreLocation
import Firebase
import FirebaseAuth

struct SettingsView: View {
    @StateObject private var settingsViewModel = SettingsViewModel()
    @StateObject private var locationViewModel = LocationViewModel()
    @EnvironmentObject var authViewModel: AuthenticationViewModel
    @ObservedObject private var localizationManager = LocalizationManager.shared
    @Environment(\.dismiss) private var dismiss
    @State private var showLanguageSelection = false
    @State private var showPrivacyPolicy = false
    @State private var showTerms = false
    @State private var showLogoutAlert = false
    @State private var showChangePassword = false
    @State private var showResetPassword = false
    @State private var showResetPasswordAlert = false
    @State private var resetPasswordMessage = ""
    
    var body: some View {
        List {
            // User Info Section
            Section {
                if authViewModel.isUserSignedIn {
                    // Show user email if signed in
                    HStack {
                        Image(systemName: "person.circle.fill")
                            .foregroundColor(.blue)
                            .font(.title2)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("signed_in_as".localized)
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(authViewModel.currentUser?.email ?? "")
                                .font(.body)
                                .foregroundColor(.primary)
                        }
                    }
                    .padding(.vertical, 4)
                    
                    // Change Password
                    Button(action: {
                        showChangePassword = true
                    }) {
                        HStack {
                            Image(systemName: "key.fill")
                            Text("change_password".localized)
                        }
                    }
                    
                    // Reset Password
                    Button(action: {
                        showResetPassword = true
                    }) {
                        HStack {
                            Image(systemName: "arrow.clockwise.circle.fill")
                            Text("reset_password".localized)
                        }
                    }
                } else {
                    // Show sign in prompt if not signed in
                    Button(action: {
                        // Request sign in - will be handled by RootView
                        UserDefaults.standard.removeObject(forKey: "hasSkippedLogin")
                        NotificationCenter.default.post(name: .requestSignIn, object: nil)
                        dismiss()
                    }) {
                        HStack {
                            Image(systemName: "person.circle.fill")
                                .foregroundColor(.blue)
                                .font(.title2)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("not_signed_in".localized)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text("sign_in_to_sync".localized)
                                    .font(.body)
                                    .foregroundColor(.blue)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.secondary)
                                .font(.caption)
                        }
                    }
                    .padding(.vertical, 4)
                }
            } header: {
                Text("account_info".localized)
            }
            
            // Language Section
            Section {
                Button(action: {
                    showLanguageSelection = true
                }) {
                    HStack {
                        Image(systemName: "globe")
                            .foregroundColor(.blue)
                        Text("language".localized)
                        Spacer()
                        HStack {
                            Text(settingsViewModel.selectedLanguage.flag)
                            Text(settingsViewModel.selectedLanguage.displayName)
                                .foregroundColor(.secondary)
                        }
                        Image(systemName: "chevron.right")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                }
            } header: {
                Text("preferences".localized)
            }
            
            // Location Permission Status Section
            Section {
                HStack {
                    Image(systemName: "location.circle")
                        .foregroundColor(settingsViewModel.locationPermissionStatusColor)
                    Text("location_permission_status".localized)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(settingsViewModel.locationPermissionStatusString)
                            .foregroundColor(settingsViewModel.locationPermissionStatusColor)
                            .fontWeight(.medium)
                        if settingsViewModel.locationPermissionStatus == .denied {
                            Button("open_settings".localized) {
                                if let url = URL(string: UIApplication.openSettingsURLString) {
                                    UIApplication.shared.open(url)
                                }
                            }
                            .font(.caption)
                            .foregroundColor(.blue)
                        }
                    }
                }
            } header: {
                Text("permissions".localized)
            }
            
            // Legal Section
            Section {
                Button(action: {
                    showPrivacyPolicy = true
                }) {
                    HStack {
                        Image(systemName: "hand.raised.fill")
                            .foregroundColor(.blue)
                        Text("privacy_and_policy".localized)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                }
                
                Button(action: {
                    showTerms = true
                }) {
                    HStack {
                        Image(systemName: "doc.text.fill")
                            .foregroundColor(.blue)
                        Text("terms".localized)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                }
            } header: {
                Text("legal".localized)
            }
            
            // Account Section
            Section {
                Button(role: .destructive, action: {
                    showLogoutAlert = true
                }) {
                    HStack {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                        Text("log_out".localized)
                    }
                }
            }
        }
        .navigationTitle("settings".localized)
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $showLanguageSelection) {
            LanguageSelectionView(settingsViewModel: settingsViewModel)
        }
        .onReceive(NotificationCenter.default.publisher(for: .languageChanged)) { _ in
            // View will automatically update when language changes due to @ObservedObject
        }
        .sheet(isPresented: $showPrivacyPolicy) {
            PrivacyPolicyView()
        }
        .sheet(isPresented: $showTerms) {
            TermsView()
        }
        .sheet(isPresented: $showChangePassword) {
            ChangePasswordView()
        }
        .alert("reset_password".localized, isPresented: $showResetPassword) {
            Button("cancel".localized, role: .cancel) {
                showResetPassword = false
            }
            Button("send_reset_email".localized) {
                if let email = authViewModel.currentUser?.email {
                    authViewModel.resetPassword(email: email)
                }
            }
        } message: {
            Text("reset_password_confirmation".localized)
        }
        .alert("password_reset".localized, isPresented: $showResetPasswordAlert) {
            Button("ok".localized) {
                showResetPasswordAlert = false
            }
        } message: {
            Text(resetPasswordMessage)
        }
        .alert("log_out".localized, isPresented: $showLogoutAlert) {
            Button("cancel".localized, role: .cancel) { }
            Button("log_out".localized, role: .destructive) {
                authViewModel.signOut()
                UserDefaults.standard.removeObject(forKey: "hasSkippedLogin")
                settingsViewModel.logout()
                dismiss()
            }
        } message: {
            Text("log_out_confirm".localized)
        }
        .onAppear {
            settingsViewModel.updateLocationPermissionStatus(locationViewModel.authorizationStatus)
        }
        .onChange(of: authViewModel.isLoading) { oldValue, newValue in
            // When loading finishes after password reset request
            if oldValue == true && newValue == false && showResetPassword {
                if authViewModel.errorMessage == nil {
                    // Success - password reset email sent
                    showResetPassword = false
                    showResetPasswordAlert = true
                    resetPasswordMessage = "password_reset_email_sent".localized
                } else {
                    // Error occurred
                    showResetPassword = false
                    showResetPasswordAlert = true
                    resetPasswordMessage = authViewModel.errorMessage ?? "error_occurred".localized
                }
            }
        }
        .onChange(of: locationViewModel.authorizationStatus) { oldValue, newValue in
            settingsViewModel.updateLocationPermissionStatus(newValue)
        }
        .localized()
    }
}

struct LanguageSelectionView: View {
    @ObservedObject var settingsViewModel: SettingsViewModel
    @ObservedObject private var localizationManager = LocalizationManager.shared
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(AppLanguage.allCases, id: \.self) { language in
                    Button(action: {
                        settingsViewModel.selectedLanguage = language
                        dismiss()
                    }) {
                        HStack {
                            Text(language.flag)
                                .font(.title2)
                            Text(language.displayName)
                                Spacer()
                            if settingsViewModel.selectedLanguage == language {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.blue)
                            }
                        }
                    }
                }
            }
            .navigationTitle("select_language".localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("done".localized) {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct PrivacyPolicyView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Privacy Policy")
                        .font(.title)
                        .fontWeight(.bold)
                        .padding(.bottom, 8)
                    
                    Text("Last Updated: January 2026")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Text("""
                    We respect your privacy and are committed to protecting your personal information. This Privacy Policy explains how we collect, use, and safeguard your data when you use our location app.
                    
                    **Information We Collect:**
                    - Location data: We collect your location information only when you explicitly save a location or when you grant permission to track your location.
                    - Device information: We may collect device-specific information to improve app performance.
                    
                    **How We Use Your Information:**
                    - To provide location tracking and saving features
                    - To improve our services
                    - To ensure app functionality
                    
                    **Data Storage:**
                    - Your saved locations are stored locally on your device
                    - We do not transmit your location data to external servers without your explicit consent
                    
                    **Your Rights:**
                    - You can delete saved locations at any time
                    - You can revoke location permissions in your device settings
                    - You can request deletion of your data
                    
                    **Contact Us:**
                    If you have questions about this Privacy Policy, please contact us through the app.
                    """)
                    .font(.body)
                }
                .padding()
            }
            .navigationTitle("Privacy Policy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct TermsView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Terms of Service")
                        .font(.title)
                        .fontWeight(.bold)
                        .padding(.bottom, 8)
                    
                    Text("Last Updated: January 2026")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Text("""
                    By using this location app, you agree to the following terms and conditions:
                    
                    **1. Use of the Service:**
                    - You must use the app in accordance with applicable laws and regulations
                    - You are responsible for maintaining the security of your device
                    - You must not use the app for any illegal purposes
                    
                    **2. Location Services:**
                    - Location services require your explicit permission
                    - You can revoke location permissions at any time through device settings
                    - We are not responsible for location accuracy provided by your device's GPS
                    
                    **3. Data and Privacy:**
                    - Your location data is stored locally on your device
                    - We respect your privacy and handle your data according to our Privacy Policy
                    - You are responsible for backing up your saved locations
                    
                    **4. Limitation of Liability:**
                    - The app is provided "as is" without warranties
                    - We are not liable for any damages resulting from app use
                    - We do not guarantee uninterrupted or error-free service
                    
                    **5. Changes to Terms:**
                    - We may update these terms from time to time
                    - Continued use of the app constitutes acceptance of updated terms
                    
                    **6. Contact:**
                    For questions about these terms, please contact us through the app.
                    """)
                    .font(.body)
                }
                .padding()
            }
            .navigationTitle("Terms of Service")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
