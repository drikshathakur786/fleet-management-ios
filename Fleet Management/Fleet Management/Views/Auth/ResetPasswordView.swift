//
//  ResetPasswordView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 02/01/26.
//

import SwiftUI

struct ResetPasswordView: View {
    @EnvironmentObject var viewModel: AuthViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var isNewPasswordVisible = false
    @State private var isConfirmPasswordVisible = false
    
    var body: some View {
        VStack(spacing: 24) {
            
            // Header
            VStack(spacing: 8) {
                Text(viewModel.mustSetPassword ? "Set Password" : "Reset Password")
                    .font(.largeTitle.bold())
                
                Text(viewModel.mustSetPassword
                     ? "Set a password to continue."
                     : "Enter a new password for \(viewModel.email)")
                    .foregroundStyle(.secondary)
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 40)
            
            // Form
            VStack(spacing: 16) {
                
                // New Password
                HStack {
                    Group {
                        if isNewPasswordVisible {
                            TextField("New Password", text: $newPassword)
                        } else {
                            SecureField("New Password", text: $newPassword)
                        }
                    }
                    
                    Button(action: {
                        withAnimation {
                            isNewPasswordVisible.toggle()
                        }
                    }) {
                        Image(systemName: isNewPasswordVisible ? "eye.slash" : "eye")
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(12)
                
                // Confirm Password
                HStack {
                    Group {
                        if isConfirmPasswordVisible {
                            TextField("Confirm Password", text: $confirmPassword)
                        } else {
                            SecureField("Confirm Password", text: $confirmPassword)
                        }
                    }
                    
                    Button(action: {
                        withAnimation {
                            isConfirmPasswordVisible.toggle()
                        }
                    }) {
                        Image(systemName: isConfirmPasswordVisible ? "eye.slash" : "eye")
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(12)
                
                // Update Button
                Button(action: {
                    Task {
                        try? await viewModel.updatePassword(password: newPassword)
                        if !viewModel.mustSetPassword {
                            dismiss()
                        }
                    }
                }) {
                    Text("Update Password")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue.opacity(isValid ? 1 : 0.6))
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .cornerRadius(10)
                }
                .disabled(!isValid)
            }
            .padding(.horizontal)
            
            Spacer()
        }
        .padding()
        .alert("Error", isPresented: $viewModel.showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage)
        }
        .interactiveDismissDisabled(viewModel.mustSetPassword)
    }
    
    var isValid: Bool {
        return newPassword.count >= 6 && newPassword == confirmPassword
    }
}

#Preview {
    ResetPasswordView()
        .environmentObject(AuthViewModel.shared)
}

