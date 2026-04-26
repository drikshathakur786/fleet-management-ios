//
//  SignUpView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 02/01/26.
//

import SwiftUI

struct SignUpViewHeading: View {
    var body: some View {
        VStack(spacing: 6) {
            Text("Create Account")
                .font(.largeTitle.bold())
                .accessibilityHeading(.h1)
            
            Text("Sign up to get started.")
                .foregroundStyle(.secondary)
                .font(.subheadline)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

struct SignUpViewForm: View {
    @EnvironmentObject var viewModel: AuthViewModel
    @FocusState private var focusedField: Field?
    
    @State private var confirmPassword = ""
    @State private var isPasswordVisible = false
    @State private var isConfirmPasswordVisible = false
    
    enum Field {
        case fullName
        case email
        case password
        case confirmPassword
    }
    
    var body: some View {
        VStack(spacing: 18) {
            
            // Full Name TextField
            HStack {
                Image(systemName: "person.fill")
                    .foregroundColor(.secondary)
                    .frame(width: 13, height: 13)
                    .accessibilityHidden(true)
                
                TextField("Full Name", text: $viewModel.name)
                    .font(.body)
                    .textContentType(.name)
                    .textInputAutocapitalization(.words)
                    .focused($focusedField, equals: .fullName)
                    .submitLabel(.next)
                    .onSubmit {
                        focusedField = .email
                    }
                    .accessibilityLabel("Full name")
                    .accessibilityHint("Enter your full name")
            }
            .padding()
            .background(Color(UIColor.secondarySystemBackground))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(focusedField == .fullName ? Color.purple : Color.clear, lineWidth: 1)
            )
            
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
                    .accessibilityHint("Enter your email address")
            }
            .padding()
            .background(Color(UIColor.secondarySystemBackground))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(focusedField == .email ? Color.purple : Color.clear, lineWidth: 1)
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
                .submitLabel(.next)
                .onSubmit {
                    focusedField = .confirmPassword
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
            
            // Confirm Password TextField
            HStack {
                Image(systemName: "lock.fill")
                    .foregroundColor(.secondary)
                    .frame(width: 13, height: 13)
                    .accessibilityHidden(true)
                
                Group {
                    if isConfirmPasswordVisible {
                        TextField("Confirm Password", text: $confirmPassword)
                            .font(.body)
                    } else {
                        SecureField("Confirm Password", text: $confirmPassword)
                            .font(.body)
                    }
                }
                .focused($focusedField, equals: .confirmPassword)
                .submitLabel(.done)
                .onSubmit {
                    Task {
                        // Handle sign up logic here
                        // For now, just call signUp if passwords match
                        if viewModel.password == confirmPassword {
                            try? await viewModel.signUp()
                        }
                    }
                }
                .accessibilityLabel("Confirm password")
                .accessibilityHint("Re-enter your password to confirm")
                
                Button(action: {
                    withAnimation {
                        isConfirmPasswordVisible.toggle()
                    }
                }) {
                    Group {
                        if #available(iOS 17.0, *) {
                            Image(systemName: isConfirmPasswordVisible ? "eye.slash.fill" : "eye.fill")
                                .contentTransition(.symbolEffect(.replace))
                        } else {
                            Image(systemName: isConfirmPasswordVisible ? "eye.slash.fill" : "eye.fill")
                        }
                    }
                    .font(.body)
                    .foregroundColor(.secondary)
                }
                .accessibilityLabel(isConfirmPasswordVisible ? "Hide confirm password" : "Show confirm password")
                .accessibilityHint("Double tap to toggle password visibility")
            }
            .padding()
            .background(Color(UIColor.secondarySystemBackground))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(focusedField == .confirmPassword ? Color.purple : Color.clear, lineWidth: 1)
            )
            
            // Sign Up Button
            StandardButton(
                title: "Create Account",
                icon: "person.badge.plus",
                action: {
                    Task {
                        try? await viewModel.signUp()
                    }
                },
                isLoading: false
            )
            .opacity((!viewModel.isValidEmail || !viewModel.isValidPassword || viewModel.password != confirmPassword || viewModel.name.isEmpty) ? 0.6 : 1.0)
            .disabled(!viewModel.isValidEmail || !viewModel.isValidPassword || viewModel.password != confirmPassword || viewModel.name.isEmpty)
            .accessibilityHint((!viewModel.isValidEmail || !viewModel.isValidPassword || viewModel.password != confirmPassword || viewModel.name.isEmpty) ? "Complete all fields to enable" : "Double tap to create your account")
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.errorMessage)
            }
            .alert("Check your inbox", isPresented: $viewModel.showEmailConfirmationAlert) {
                Button("OK", role: .cancel) {
                    viewModel.authAction = .signIn
                }
            } message: {
                Text("Please confirm your email address to continue.")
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

struct SignUpViewBottom: View {
    @EnvironmentObject var viewModel: AuthViewModel
    
    var body: some View {
        VStack(spacing: 20) {
            
            // Login Prompt
            Button(action: {
                viewModel.authAction = .signIn
            }) {
                HStack(spacing: 4) {
                    Text("Already have an account?")
                        .foregroundColor(.secondary)
                    Text("Login")
                        .fontWeight(.semibold)
                        .foregroundStyle(.purple)
                }
                .font(.callout)
            }
            .accessibilityLabel("Already have an account? Login")
            .accessibilityHint("Double tap to go to login screen")
            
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

struct SignUpView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 36) {
                Spacer()
                    .frame(height: 60)
                
                SignUpViewHeading()
                
                SignUpViewForm()
                
                Spacer(minLength: 10)
                
                SignUpViewBottom()
                
                Spacer()
            }
            .padding(.horizontal)
        }
    }
}

#Preview {
    SignUpView()
        .environmentObject(AuthViewModel.shared)
}
