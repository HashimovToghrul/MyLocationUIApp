//
//  LoginView.swift
//  MyLocationUIApp
//
//  Created by Togrul Hashimov on 12.01.26.
//

import SwiftUI

struct LoginView: View {
    @StateObject private var authViewModel = AuthenticationViewModel()
    @Binding var isLoggedIn: Bool
    @Binding var isSkipped: Bool
    @ObservedObject private var localizationManager = LocalizationManager.shared
    
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var isSignUp = false
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var showForgotPassword = false
    @State private var showForgotPasswordAlert = false
    @State private var forgotPasswordMessage = ""
    
    var body: some View {
        VStack(spacing: 30) {
            // Language picker at top
            HStack {
                Spacer()
                LanguagePickerView()
                    .padding(.trailing)
                    .padding(.top, 8)
            }
            
            Spacer()
            
            // App Logo/Icon
            Image(systemName: "mappin.circle.fill")
                .font(.system(size: 80))
                .foregroundColor(.blue)
                .padding(.bottom, 20)
            
            Text("login_app_title".localized)
                .font(.largeTitle)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .padding(.horizontal)
            
            Text("login_subtitle".localized)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .padding(.horizontal)
            
            Spacer()
            
            // Login Form
            VStack(spacing: 20) {
                TextField("email".localized, text: $email)
                    .textFieldStyle(.roundedBorder)
                    .autocapitalization(.none)
                    .keyboardType(.emailAddress)
                    .autocorrectionDisabled()
                
                SecureField("password".localized, text: $password)
                    .textFieldStyle(.roundedBorder)
                
                if showError {
                    Text(errorMessage)
                        .font(.caption)
                        .foregroundColor(.red)
                }
                
                // Sign In/Sign Up Button
                Button(action: {
                    handleAuth()
                }) {
                    HStack {
                        if authViewModel.isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Text(isSignUp ? "sign_up".localized : "sign_in".localized)
                                .fontWeight(.semibold)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
                .disabled(authViewModel.isLoading || email.isEmpty || password.isEmpty)
                
                // Toggle Sign Up/Sign In
                Button(action: {
                    withAnimation {
                        isSignUp.toggle()
                        showError = false
                    }
                }) {
                    Text(isSignUp ? "already_have_account".localized : "dont_have_account".localized)
                        .font(.caption)
                        .foregroundColor(.blue)
                }
                
                // Forgot Password (only show in sign in mode)
                if !isSignUp {
                    Button(action: {
                        showForgotPassword = true
                    }) {
                        Text("forgot_password".localized)
                            .font(.caption)
                            .foregroundColor(.blue)
                    }
                }
            }
            .padding(.horizontal, 40)
            
            // Divider
            HStack {
                Rectangle()
                    .frame(height: 1)
                    .foregroundColor(.gray.opacity(0.3))
                Text("or".localized)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal)
                Rectangle()
                    .frame(height: 1)
                    .foregroundColor(.gray.opacity(0.3))
            }
            .padding(.horizontal, 40)
            .padding(.top, 10)
            
            // Continue Without Account Button - More Visible
            Button(action: {
                skipLogin()
            }) {
                HStack {
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.title3)
                    Text("continue_without_account".localized)
                        .fontWeight(.semibold)
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(
                    LinearGradient(
                        colors: [Color.orange, Color.orange.opacity(0.8)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(12)
                .shadow(color: Color.orange.opacity(0.3), radius: 8, x: 0, y: 4)
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 40)
            
            Spacer()
        }
        .localized()
        .alert("forgot_password".localized, isPresented: $showForgotPassword) {
            TextField("email".localized, text: $email)
            Button("cancel".localized, role: .cancel) {
                showForgotPassword = false
            }
            Button("send_reset_email".localized) {
                if !email.isEmpty {
                    authViewModel.resetPassword(email: email)
                }
            }
        } message: {
            Text("enter_email_for_reset".localized)
        }
        .alert("password_reset".localized, isPresented: $showForgotPasswordAlert) {
            Button("ok".localized) {
                showForgotPasswordAlert = false
            }
        } message: {
            Text(forgotPasswordMessage)
        }
        .onChange(of: authViewModel.isAuthenticated) { oldValue, newValue in
            if newValue {
                isLoggedIn = true
            }
        }
        .onChange(of: authViewModel.errorMessage) { oldValue, newValue in
            if let error = newValue {
                errorMessage = error
                showError = true
            }
        }
        .onChange(of: authViewModel.isLoading) { oldValue, newValue in
            // When loading finishes after password reset request
            if oldValue == true && newValue == false && showForgotPassword {
                if authViewModel.errorMessage == nil {
                    // Success - password reset email sent
                    showForgotPassword = false
                    showForgotPasswordAlert = true
                    forgotPasswordMessage = "password_reset_email_sent".localized
                } else {
                    // Error occurred
                    showForgotPassword = false
                    if let error = authViewModel.errorMessage {
                        errorMessage = error
                        showError = true
                    }
                }
            }
        }
    }
    
    private func handleAuth() {
        showError = false
        if isSignUp {
            authViewModel.signUp(email: email, password: password)
        } else {
            authViewModel.signIn(email: email, password: password)
        }
    }
    
    private func skipLogin() {
        UserDefaults.standard.set(true, forKey: "hasSkippedLogin")
        isSkipped = true
    }
}

#Preview {
    LoginView(isLoggedIn: .constant(false), isSkipped: .constant(false))
}
