//
//  LoginView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 02/01/26.
//

import SwiftUI

struct LoginViewHeading: View {
    var body: some View {
        VStack(spacing: 6) {
            Text("Login")
                .font(.largeTitle.bold())
                .accessibilityHeading(.h1)
            
            Text("Welcome back! Please sign in to continue.")
                .foregroundStyle(.secondary)
                .font(.subheadline)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

struct LoginForm: View {
    @EnvironmentObject var viewModel: AuthViewModel
    @FocusState private var focusedField: Field?
    
    @State private var isPasswordVisible = false
    @State private var showEmailRequiredAlert = false
    
    enum Field {
        case email
        case password
    }
    
    var body: some View {
        VStack(spacing: 20) {
            
            // Email TextField
            HStack {
                Image(systemName: "envelope.fill")
                    .foregroundColor(.secondary)
                    .frame(width: 13, height: 13)
                    .accessibilityHidden(true)
                
                TextField("Email", text: $viewModel.email)
                    .font(.body)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .focused($focusedField, equals: .email)
                    .submitLabel(.next)
                    .onSubmit {
                        focusedField = .password
                    }
                    .accessibilityLabel("Email address")
                    .accessibilityHint("Enter your email address to sign in")
            }
            .padding()
            .background(Color(UIColor.secondarySystemBackground))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(focusedField == .email ? Color.blue : Color.clear, lineWidth: 1)
            )
            
            // Password TextField
            HStack {
                Image(systemName: "lock.fill")
                    .foregroundColor(.secondary)
                    .frame(width: 13, height: 13)
                    .accessibilityHidden(true)
                
                Group {
                    if isPasswordVisible {
                        TextField("Password", text: $viewModel.password)
                            .font(.body)
                    } else {
                        SecureField("Password", text: $viewModel.password)
                            .font(.body)
                    }
                }
                .focused($focusedField, equals: .password)
                .submitLabel(.done)
                .onSubmit {
                    Task {
                        try? await viewModel.signIn()
                    }
                }
                .accessibilityLabel("Password")
                .accessibilityHint("Enter your password")
                
                Button(action: {
                    withAnimation {
                        isPasswordVisible.toggle()
                    }
                }) {
                    Group {
                        if #available(iOS 17.0, *) {
                            Image(systemName: isPasswordVisible ? "eye.slash.fill" : "eye.fill")
                                .contentTransition(.symbolEffect(.replace))
                        } else {
                            Image(systemName: isPasswordVisible ? "eye.slash.fill" : "eye.fill")
                        }
                    }
                    .font(.body)
                    .foregroundColor(.secondary)
                }
                .accessibilityLabel(isPasswordVisible ? "Hide password" : "Show password")
                .accessibilityHint("Double tap to toggle password visibility")
            }
            .padding()
            .background(Color(UIColor.secondarySystemBackground))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(focusedField == .password ? Color.purple : Color.clear, lineWidth: 1)
            )
            
            // Login Button
            StandardButton(
                title: "Log In",
                icon: "arrow.right",
                action: {
                    Task {
                        try? await viewModel.signIn()
                    }
                },
                isLoading: false // Add loading state if available in ViewModel
            )
            .opacity((!viewModel.isValidEmail || !viewModel.isValidPassword) ? 0.6 : 1.0)
            .disabled(!viewModel.isValidEmail || !viewModel.isValidPassword)
            .accessibilityHint((!viewModel.isValidEmail || !viewModel.isValidPassword) ? "Enter valid email and password to enable" : "Double tap to sign in")
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.errorMessage)
            }
            
            Button(action: {
                if viewModel.email.isEmpty {
                    showEmailRequiredAlert = true
                } else {
                    Task {
                        try? await viewModel.forgotPassword()
                    }
                }
            }) {
                Text("Forgot your password?")
                    .font(.callout)
                    .foregroundStyle(.purple)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .accessibilityLabel("Forgot your password")
            .accessibilityHint("Double tap to reset your password")
            .alert("Email Required", isPresented: $showEmailRequiredAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Please enter your email address to reset your password.")
            }
            .alert("Check your inbox", isPresented: $viewModel.showForgotPasswordSuccess) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Check your email inbox for password reset instructions.")
            }
            
            // Separator
            HStack {
                Rectangle().frame(height: 1).foregroundStyle(.secondary.opacity(0.3))
                    .accessibilityHidden(true)
                Text("OR")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Rectangle().frame(height: 1).foregroundStyle(.secondary.opacity(0.3))
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 10)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Or")
            
            // Social Buttons
            ContinueWithGoogleButton()
            ContinueWithAppleButton()
        }
    }
}

struct LoginViewBottom: View {
    @EnvironmentObject var viewModel: AuthViewModel
    
    var body: some View {
        VStack(spacing: 20) {
            
            // Sign Up Prompt
            Button(action: {
                viewModel.authAction = .signUp
            }) {
                HStack(spacing: 4) {
                    Text("Don't have an account?")
                        .foregroundColor(.secondary)
                    Text("Sign Up")
                        .fontWeight(.semibold)
                        .foregroundStyle(.purple)
                }
                .font(.callout)
            }
            
            // Terms Text
            Text("By continuing, you agree to our Terms of Service and Privacy Policy.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .frame(maxWidth: .infinity)
    }
}

struct LoginView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 36) {
                Spacer()
                    .frame(height: 60)
                
                LoginViewHeading()
                
                LoginForm()
                
                Spacer(minLength: 10)
                
                LoginViewBottom()
                
                Spacer()
            }
            .padding(.horizontal)
        }
    }
}

#Preview {
    LoginView()
        .environmentObject(AuthViewModel.shared)
}

