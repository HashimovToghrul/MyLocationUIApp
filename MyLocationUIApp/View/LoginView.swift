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
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 0) {
                    // Language picker at top
                    HStack {
                        Spacer()
                        LanguagePickerView()
                            .padding(.trailing, 20)
                            .padding(.top, 8)
                    }
                    
                    // Content container with proper spacing
                    VStack(spacing: 32) {
                        // App Logo/Icon
                        Image(systemName: "mappin.circle.fill")
                            .font(.system(size: 80))
                            .foregroundColor(.blue)
                            .padding(.top, 40)
                        
                        // Title and Subtitle
                        VStack(spacing: 8) {
                            Text("login_app_title".localized)
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .minimumScaleFactor(0.7)
                            
                            Text("login_subtitle".localized)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                        }
                        .padding(.horizontal, 32)
                        
                        // Login Form
                        VStack(spacing: 16) {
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
                                    .frame(maxWidth: .infinity, alignment: .leading)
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
                                .padding(.vertical, 14)
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .cornerRadius(12)
                            }
                            .disabled(authViewModel.isLoading || email.isEmpty || password.isEmpty)
                            
                            // Toggle Sign Up/Sign In and Forgot Password
                            VStack(spacing: 8) {
                                Button(action: {
                                    withAnimation {
                                        isSignUp.toggle()
                                        showError = false
                                    }
                                }) {
                                    Text(isSignUp ? "already_have_account".localized : "dont_have_account".localized)
                                        .font(.subheadline)
                                        .foregroundColor(.blue)
                                }
                                
                                // Forgot Password (only show in sign in mode)
                                if !isSignUp {
                                    Button(action: {
                                        showForgotPassword = true
                                    }) {
                                        Text("forgot_password".localized)
                                            .font(.subheadline)
                                            .foregroundColor(.blue)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 32)
                        .padding(.top, 8)
                        
                        // Divider
                        HStack(spacing: 12) {
                            Rectangle()
                                .frame(height: 1)
                                .foregroundColor(.gray.opacity(0.3))
                            Text("or".localized)
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Rectangle()
                                .frame(height: 1)
                                .foregroundColor(.gray.opacity(0.3))
                        }
                        .padding(.horizontal, 32)
                        .padding(.top, 8)
                        
                        // Continue Without Account Button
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
                            .padding(.vertical, 14)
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
                        .padding(.horizontal, 32)
                        .padding(.top, 16)
                        .padding(.bottom, 40)
                    }
                    .frame(minHeight: geometry.size.height - geometry.safeAreaInsets.top - geometry.safeAreaInsets.bottom)
                }
            }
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
