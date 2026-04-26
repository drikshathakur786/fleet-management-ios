//
//  ProfileView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 07/01/26.
//

import SwiftUI
import Supabase

struct ProfileView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var showSignOutAlert = false
    @State private var userProfile: UserProfile?
    @State private var isLoading = false

    var body: some View {
        NavigationView {
            List {
                Section("Account Information") {
                    if isLoading {
                        HStack {
                            ProgressView()
                            Text("Loading profile...")
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        LabeledContent("Email", value: userProfile?.email ?? authViewModel.email)
                        LabeledContent("Name", value: userProfile?.fullName ?? (authViewModel.name.isEmpty ? "—" : authViewModel.name))
                        LabeledContent("Phone", value: userProfile?.phone ?? "—")
                        LabeledContent("Role", value: authViewModel.userRole?.displayName ?? "Unknown")
                    }
                }
                
                if let profile = userProfile, let address = profile.address, !address.isEmpty {
                    Section("Address") {
                        Text(address)
                            .foregroundStyle(.primary)
                    }
                }
                
                Section("Account Details") {
                    if let profile = userProfile {
                        LabeledContent("Member Since", value: formatDate(profile.createdAt))
                    }
                }

                if authViewModel.userRole == .admin {
                    Section("Fleet Manager Actions") {
                        Button {
                            Task {
                                await checkAdminStatus()
                            }
                        } label: {
                            if isCheckingAdmin {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle())
                            } else {
                                Text("Check Fleet Manager Status")
                            }
                        }
                        .disabled(isCheckingAdmin)

                        if let adminStatusMessage = adminStatusMessage {
                            Text(adminStatusMessage)
                                .font(.caption)
                                .foregroundColor(isAdmin ? .green : .red)
                        }
                    }
                }

                Section {
                    Button(role: .destructive) {
                        showSignOutAlert = true
                    } label: {
                        Text("Log Out")
                    }
                }
            }
            .navigationTitle("Profile")
            .refreshable {
                await loadProfile()
            }
            .task {
                await loadProfile()
            }
            .alert("Log Out", isPresented: $showSignOutAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Log Out", role: .destructive) {
                    Task {
                        try? await authViewModel.signOut()
                    }
                }
            } message: {
                Text("Are you sure you want to log out?")
            }
        }
    }

    @State private var isCheckingAdmin = false
    @State private var adminStatusMessage: String?
    @State private var isAdmin = false
    
    private func loadProfile() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let session = try await authViewModel.supabase.auth.session
            
            struct ProfileResponse: Decodable {
                let id: String
                let role: String
                let fullName: String?
                let phone: String?
                let address: String?
                let createdAt: String
                
                enum CodingKeys: String, CodingKey {
                    case id
                    case role
                    case fullName = "full_name"
                    case phone
                    case address
                    case createdAt = "created_at"
                }
            }
            
            let response: ProfileResponse = try await authViewModel.supabase
                .from("profiles")
                .select()
                .eq("id", value: session.user.id.uuidString)
                .single()
                .execute()
                .value
            
            userProfile = UserProfile(
                id: response.id,
                email: session.user.email ?? "Unknown",
                fullName: response.fullName,
                phone: response.phone,
                address: response.address,
                role: response.role,
                createdAt: response.createdAt
            )
        } catch {
            print("Error loading profile: \(error.localizedDescription)")
        }
    }

    private func checkAdminStatus() async {
        isCheckingAdmin = true
        adminStatusMessage = nil
        
        do {
            let session = try await authViewModel.supabase.auth.session
            let response: [ProfileResponse] = try await authViewModel.supabase
                .from("profiles")
                .select()
                .eq("id", value: session.user.id.uuidString)
                .execute()
                .value
            
            if let profile = response.first {
                self.isAdmin = profile.role == "admin"
                self.adminStatusMessage = profile.role == "admin" ? "You are a Fleet Manager" : "You are NOT a Fleet Manager"
            } else {
                self.isAdmin = false
                self.adminStatusMessage = "User profile not found"
            }
        } catch {
            self.isAdmin = false
            self.adminStatusMessage = "Error: \(error.localizedDescription)"
        }
        
        isCheckingAdmin = false
    }
    
    private func formatDate(_ isoString: String) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let date = formatter.date(from: isoString) else { return isoString }
        
        let displayFormatter = DateFormatter()
        displayFormatter.dateStyle = .long
        displayFormatter.timeStyle = .none
        return displayFormatter.string(from: date)
    }
}

// Helper struct for profile data
struct UserProfile {
    let id: String
    let email: String
    let fullName: String?
    let phone: String?
    let address: String?
    let role: String
    let createdAt: String
}

// Helper response struct for admin check
private struct ProfileResponse: Decodable {
    let id: String
    let role: String
    let fullName: String?
    
    enum CodingKeys: String, CodingKey {
        case id
        case role
        case fullName = "full_name"
    }
}

#Preview {
    ProfileView()
        .environmentObject(AuthViewModel.shared)
}


