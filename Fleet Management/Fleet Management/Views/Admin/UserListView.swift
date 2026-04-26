//
//  UserListView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 07/01/26.
//

import SwiftUI
import Supabase

struct UserListView: View {
    @State private var users: [UserInfo] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    // Inject the shared EdgeFunctionClient or create a new one
    // We already have EdgeFunctionClient in AdminViewModel or we can make it here.
    private let edge = EdgeFunctionClient()

    var body: some View {
        List {
            if isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
            } else if let errorMessage = errorMessage {
                Text("Error: \(errorMessage)")
                    .foregroundColor(.red)
            } else {
                ForEach(users) { user in
                    NavigationLink(destination: UserDetailView(user: user, onUpdate: {
                        await fetchUsers()
                    })) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(user.email ?? "No Email")
                                .font(.headline)
                            
                            HStack {
                                Text(user.role.capitalized)
                                    .font(.caption)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2)
                                    .background(roleColor(for: user.role))
                                    .foregroundColor(.white)
                                    .clipShape(Capsule())
                                
                                Spacer()
                                
                                if let lastSignIn = user.last_sign_in {
                                    Text("Last active: \(formatDate(lastSignIn))")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                } else {
                                    Text("Never logged in")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle("Users")
        .task {
            await fetchUsers()
        }
        .refreshable {
            await fetchUsers()
        }
    }
    
    private func fetchUsers() async {
        isLoading = true
        errorMessage = nil
        
        do {
            let response: UserListResponse = try await edge.invoke("list-users", body: EmptyBody())
            if response.ok {
                self.users = response.users
            } else {
                self.errorMessage = "Failed to load users"
            }
        } catch {
            self.errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    private func roleColor(for role: String) -> Color {
        switch role {
        case "admin": return .orange
        case "driver": return .blue
        case "maintainer": return .green
        default: return .gray
        }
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

// Helper for empty body request
struct EmptyBody: Encodable {}

#Preview {
    NavigationView {
        UserListView()
    }
}
