//
//  CreateUserView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 07/01/26.
//

import SwiftUI

struct CreateUserView: View {
    @StateObject private var viewModel = AdminViewModel.shared
    
    private var isFormValid: Bool {
        let trimmedEmail = viewModel.email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return !trimmedEmail.isEmpty && isValidEmail(trimmedEmail)
    }
    
    private func isValidEmail(_ email: String) -> Bool {
        let emailRegEx = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let pred = NSPredicate(format: "SELF MATCHES %@", emailRegEx)
        return pred.evaluate(with: email)
    }
    
    var body: some View {
        Form {
            Section("Account Information") {
                TextField("Email", text: $viewModel.email)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.emailAddress)
                    .autocorrectionDisabled()
                    .textContentType(.emailAddress)
                    .accessibilityLabel("Email")
                    .accessibilityHint("Required field. Enter a valid email address")
                
                Picker("Role", selection: $viewModel.selectedRole) {
                    Text("Fleet Manager").tag(UserRole.admin)
                    Text("Driver").tag(UserRole.driver)
                    Text("Maintenance Personal").tag(UserRole.maintainer)
                }
                .accessibilityLabel("Role")
                .accessibilityHint("Select the user role")
            }
            
            Section("Personal Information") {
                TextField("Full Name", text: $viewModel.fullName)
                    .textInputAutocapitalization(.words)
                    .textContentType(.name)
                    .accessibilityLabel("Full Name")
                    .accessibilityHint("Optional. Enter the user's full name")
                
                TextField("Phone Number", text: $viewModel.phone)
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
                    .accessibilityLabel("Phone Number")
                    .accessibilityHint("Optional. Enter the user's phone number")
            }
            
            Section("Address") {
                TextEditor(text: $viewModel.address)
                    .frame(minHeight: 60)
                    .accessibilityLabel("Address")
                    .accessibilityHint("Optional. Enter the user's address")
            }
            
            Section {
                Button {
                    Task { await viewModel.createUser() }
                } label: {
                    HStack {
                        Spacer()
                        if viewModel.isSubmitting {
                            ProgressView()
                        } else {
                            Text("Send Invite")
                                .fontWeight(.semibold)
                        }
                        Spacer()
                    }
                }
                .disabled(viewModel.isSubmitting || !isFormValid)
                .accessibilityLabel(viewModel.isSubmitting ? "Sending invite, please wait" : "Send Invite")
                .accessibilityHint(isFormValid ? "Double tap to send invitation email" : "Enter a valid email address to enable this button")
            }
            
            Section {
                Text("The user will receive an invite email. When they open the link in the app, they’ll be required to set a password before continuing.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Fleet Manager Dashboard")
        .alert("Create User", isPresented: $viewModel.showResultAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.resultMessage)
        }
    }
}


#Preview {
    NavigationView {
        CreateUserView()
    }
}
