//
//  ChangePasswordView.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import SwiftUI

struct ChangePasswordView: View {
    @EnvironmentObject var authViewModel: AuthenticationViewModel
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var localizationManager = LocalizationManager.shared
    
    @State private var currentPassword: String = ""
    @State private var newPassword: String = ""
    @State private var confirmPassword: String = ""
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var showSuccessAlert = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField("current_password".localized, text: $currentPassword)
                    SecureField("new_password".localized, text: $newPassword)
                    SecureField("confirm_new_password".localized, text: $confirmPassword)
                } header: {
                    Text("password_details".localized)
                }
                
                if showError {
                    Section {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
            }
            .navigationTitle("change_password".localized)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("cancel".localized) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("save".localized) {
                        changePassword()
                    }
                    .disabled(currentPassword.isEmpty || newPassword.isEmpty || confirmPassword.isEmpty || authViewModel.isLoading)
                }
            }
            .alert("success".localized, isPresented: $showSuccessAlert) {
                Button("ok".localized) {
                    dismiss()
                }
            } message: {
                Text("password_changed_successfully".localized)
            }
        }
        .localized()
        .onChange(of: authViewModel.errorMessage) { oldValue, newValue in
            if let error = newValue {
                errorMessage = error
                showError = true
            } else if oldValue != nil && newValue == nil && !authViewModel.isLoading {
                // Password change succeeded (error cleared and not loading)
                showSuccessAlert = true
                showError = false
            }
        }
        .onChange(of: authViewModel.isLoading) { oldValue, newValue in
            if oldValue == true && newValue == false && authViewModel.errorMessage == nil {
                // Loading finished with no error - success!
                showSuccessAlert = true
                showError = false
            }
        }
    }
    
    private func changePassword() {
        // Validate passwords match
        guard newPassword == confirmPassword else {
            errorMessage = "passwords_do_not_match".localized
            showError = true
            return
        }
        
        // Validate password length
        guard newPassword.count >= 6 else {
            errorMessage = "password_too_short".localized
            showError = true
            return
        }
        
        showError = false
        authViewModel.changePassword(currentPassword: currentPassword, newPassword: newPassword)
    }
}

#Preview {
    ChangePasswordView()
        .environmentObject(AuthenticationViewModel())
}
