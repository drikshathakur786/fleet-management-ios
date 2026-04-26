//
//  UserDetailView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 08/01/26.
//

import SwiftUI
import Supabase

struct UserDetailView: View {
    let user: UserInfo
    @State private var selectedRole: String
    @State private var editedFullName: String
    @State private var editedPhone: String
    @State private var editedAddress: String
    @State private var isUpdating = false
    @State private var isDeleting = false
    @State private var showDeleteConfirmation = false
    @State private var showUpdateConfirmation = false
    @State private var showEditSheet = false
    @State private var message: String?
    @State private var isSuccess = false
    
    // Callback to refresh the parent list if needed
    var onUpdate: () async -> Void
    
    // We need dismiss action
    @Environment(\.dismiss) var dismiss

    private let edge = EdgeFunctionClient()
    private let supabase = AuthViewModel.shared.supabase
    
    init(user: UserInfo, onUpdate: @escaping () async -> Void) {
        self.user = user
        self._selectedRole = State(initialValue: user.role)
        self._editedFullName = State(initialValue: user.full_name ?? "")
        self._editedPhone = State(initialValue: user.phone ?? "")
        self._editedAddress = State(initialValue: user.address ?? "")
        self.onUpdate = onUpdate
    }
    
    var body: some View {
        Form {
            Section(header: Text("User Information")) {
                LabeledContent("Email", value: user.email ?? "Unknown")
                LabeledContent("Name", value: user.full_name ?? "—")
                LabeledContent("Phone", value: user.phone ?? "—")
                if let address = user.address, !address.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Address")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(address)
                            .font(.body)
                    }
                }
                LabeledContent("Created At", value: formatDate(user.created_at))
                LabeledContent("Last Sign In", value: user.last_sign_in != nil ? formatDate(user.last_sign_in!) : "Never")
                
                Button {
                    showEditSheet = true
                } label: {
                    Label("Edit Profile", systemImage: "pencil")
                }
                .accessibilityLabel("Edit Profile")
                .accessibilityHint("Double tap to edit user profile information")
            }
            
            Section(header: Text("Role Management")) {
                Picker("Role", selection: $selectedRole) {
                    Text("Fleet Manager").tag("admin")
                    Text("Driver").tag("driver")
                    Text("Maintenance Personal").tag("maintainer")
                }
                .pickerStyle(.menu)
                .accessibilityLabel("User Role")
                .accessibilityHint("Select user role. Current role: \(user.role.capitalized)")
                
                if selectedRole != user.role {
                    Button("Update Role") {
                        showUpdateConfirmation = true
                    }
                    .disabled(isUpdating)
                    .accessibilityLabel("Update Role")
                    .accessibilityHint("Double tap to update user role from \(user.role.capitalized) to \(selectedRole.capitalized)")
                }
            }
            
            Section {
                Button(role: .destructive) {
                    showDeleteConfirmation = true
                } label: {
                    if isDeleting {
                        ProgressView()
                    } else {
                        Text("Delete User")
                    }
                }
                .disabled(isDeleting)
                .accessibilityLabel("Delete User")
                .accessibilityHint("Double tap to delete user. This action cannot be undone")
            }
            
            if let message = message {
                Section {
                    Text(message)
                        .foregroundColor(isSuccess ? .green : .red)
                }
            }
        }
        .navigationTitle("User Details")
        .sheet(isPresented: $showEditSheet) {
            EditUserProfileSheet(
                fullName: $editedFullName,
                phone: $editedPhone,
                address: $editedAddress,
                userId: user.id,
                onSave: { await saveProfileChanges() }
            )
        }
        .alert("Confirm Role Update", isPresented: $showUpdateConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Update") {
                Task { await updateUserRole() }
            }
        } message: {
            Text("Are you sure you want to change this user's role from \(user.role.capitalized) to \(selectedRole.capitalized)?")
        }
        .alert("Delete User", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                Task { await deleteUser() }
            }
        } message: {
            Text("Are you sure you want to delete \(user.email ?? "this user")? This action cannot be undone.")
        }
        .onDisappear {
            Task { await onUpdate() }
        }
    }
    
    private func saveProfileChanges() async {
        isUpdating = true
        message = nil
        
        struct ProfileUpdate: Encodable {
            let fullName: String?
            let phone: String?
            let address: String?
            
            enum CodingKeys: String, CodingKey {
                case fullName = "full_name"
                case phone
                case address
            }
        }
        
        do {
            let update = ProfileUpdate(
                fullName: editedFullName.isEmpty ? nil : editedFullName,
                phone: editedPhone.isEmpty ? nil : editedPhone,
                address: editedAddress.isEmpty ? nil : editedAddress
            )
            
            try await supabase
                .from("profiles")
                .update(update)
                .eq("id", value: user.id.uuidString)
                .execute()
            
            isSuccess = true
            message = "Profile updated successfully."
            showEditSheet = false
            await onUpdate()
        } catch {
            isSuccess = false
            message = "Update failed: \(error.localizedDescription)"
        }
        
        isUpdating = false
    }
    
    private func updateUserRole() async {
        isUpdating = true
        message = nil
        
        struct UpdateRoleRequest: Encodable {
            let userId: String
            let newRole: String
        }
        
        do {
            let _: EmptyResponse = try await edge.invoke("update-user-role", body: UpdateRoleRequest(userId: user.id.uuidString.lowercased(), newRole: selectedRole))
            isSuccess = true
            message = "Role updated successfully."
        } catch {
            isSuccess = false
            message = "Update failed: \(error.localizedDescription)"
        }
        
        isUpdating = false
    }
    
    private func deleteUser() async {
        isDeleting = true
        message = nil
        
        struct DeleteUserRequest: Encodable {
            let userId: String
        }
        
        do {
            let _: EmptyResponse = try await edge.invoke("delete-user", body: DeleteUserRequest(userId: user.id.uuidString.lowercased()))
            isSuccess = true
            message = "User deleted."
            await onUpdate()
            // Dismiss after a short delay so user sees success
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            dismiss()
        } catch {
            isSuccess = false
            message = "Delete failed: \(error.localizedDescription)"
        }
        
        isDeleting = false
    }
    
    private func formatDate(_ isoString: String) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let date = formatter.date(from: isoString) else { return isoString }
        
        let displayFormatter = DateFormatter()
        displayFormatter.dateStyle = .medium
        displayFormatter.timeStyle = .short
        return displayFormatter.string(from: date)
    }
}

// MARK: - Edit Profile Sheet
struct EditUserProfileSheet: View {
    @Binding var fullName: String
    @Binding var phone: String
    @Binding var address: String
    let userId: UUID
    let onSave: () async -> Void
    
    @Environment(\.dismiss) var dismiss
    @State private var isSaving = false
    
    var body: some View {
        NavigationView {
            Form {
                Section("Personal Information") {
                    TextField("Full Name", text: $fullName)
                        .textInputAutocapitalization(.words)
                    TextField("Phone Number", text: $phone)
                        .keyboardType(.phonePad)
                }
                
                Section("Address") {
                    TextEditor(text: $address)
                        .frame(minHeight: 80)
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task {
                            isSaving = true
                            await onSave()
                            isSaving = false
                            dismiss()
                        }
                    } label: {
                        if isSaving {
                            ProgressView()
                        } else {
                            Text("Save")
                                .fontWeight(.semibold)
                        }
                    }
                    .disabled(isSaving)
                }
            }
        }
    }
}

struct EmptyResponse: Decodable {
    let ok: Bool
    let message: String?
}

