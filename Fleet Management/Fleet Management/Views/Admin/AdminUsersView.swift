//
//  AdminUsersView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 08/01/26.
//

import SwiftUI

struct AdminUsersView: View {
    @State private var searchText = ""
    @State private var selectedFilter: UserRole? = nil
    @State private var showingCreateUser = false
    
    @State private var users: [UserInfo] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    private let edge = EdgeFunctionClient()
    
    private var currentFilterName: String {
        switch selectedFilter {
        case .admin: return "Fleet Managers"
        case .driver: return "Drivers"
        case .maintainer: return "Maintenance Personal"
        case nil: return "All"
        }
    }
    
    var filteredUsers: [UserInfo] {
        var result = users
        
        // Apply role filter
        if let filter = selectedFilter {
            result = result.filter { $0.role.lowercased() == filter.rawValue }
        }
        
        // Apply search filter
        if !searchText.isEmpty {
            result = result.filter { user in
                (user.email?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
        
        return result
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // User List Content
            ScrollView {
                VStack(spacing: 16) {
                    // Stats Overview
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        UserStatCard(
                            title: "Fleet Managers",
                            count: users.filter { $0.role.lowercased() == "admin" }.count,
                            color: .purple,
                            icon: "shield.fill"
                        )
                        UserStatCard(
                            title: "Drivers",
                            count: users.filter { $0.role.lowercased() == "driver" }.count,
                            color: .blue,
                            icon: "car.fill"
                        )
                        UserStatCard(
                            title: "Maintenance Personal",
                            count: users.filter { $0.role.lowercased() == "maintainer" }.count,
                            color: .orange,
                            icon: "wrench.fill"
                        )
                    }
                    
                    // Content
                    if isLoading {
                        ProgressView("Loading users...")
                            .frame(maxWidth: .infinity)
                            .padding(40)
                            .background(Color(UIColor.secondarySystemBackground))
                            .cornerRadius(12)
                    } else if let errorMessage = errorMessage {
                        VStack(spacing: 16) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 60))
                                .foregroundStyle(.red.opacity(0.3))
                            
                            Text("Error")
                                .font(.headline)
                                .foregroundStyle(.secondary)
                            
                            Text(errorMessage)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                            
                            Button("Retry") {
                                Task {
                                    await fetchUsers()
                                }
                            }
                            .foregroundColor(.white)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.purple)
                            .cornerRadius(10)
                            .accessibilityLabel("Retry")
                            .accessibilityHint("Double tap to retry loading users")
                        }
                        .padding(40)
                        .frame(maxWidth: .infinity)
                        .background(Color(UIColor.secondarySystemBackground))
                        .cornerRadius(12)
                    } else if filteredUsers.isEmpty {
                        // Empty State
                        VStack(spacing: 20) {
                            Image(systemName: "person.3.fill")
                                .font(.system(size: 60))
                                .foregroundStyle(.purple.opacity(0.3))
                            
                            Text(searchText.isEmpty && selectedFilter == nil ? "No users found" : "No matching users")
                                .font(.headline)
                                .foregroundStyle(.secondary)
                            
                            Text(searchText.isEmpty && selectedFilter == nil ? "Add users to start managing your team" : "Try adjusting your filters")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                            
                            if searchText.isEmpty && selectedFilter == nil {
                                Button(action: {
                                    showingCreateUser = true
                                }) {
                                    HStack {
                                        Image(systemName: "person.badge.plus")
                                        Text("Create User")
                                    }
                                    .foregroundColor(.white)
                                    .padding()
                                    .frame(maxWidth: .infinity)
                                    .background(Color.purple)
                                    .cornerRadius(12)
                                }
                                .padding(.horizontal, 40)
                                .accessibilityLabel("Create User")
                                .accessibilityHint("Double tap to create a new user")
                            }
                        }
                        .padding(40)
                        .frame(maxWidth: .infinity)
                        .background(Color(UIColor.secondarySystemBackground))
                        .cornerRadius(12)
                    } else {
                        // User List
                        LazyVStack(spacing: 12) {
                            ForEach(filteredUsers) { user in
                                NavigationLink(destination: UserDetailView(user: user, onUpdate: {
                                    await fetchUsers()
                                })) {
                                    UserCard(user: user)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                    }
                }
                .padding()
            }
            .background(Color(UIColor.systemGroupedBackground))
            .refreshable {
                await fetchUsers()
            }
        }
        .navigationTitle("Users")
        .searchable(text: $searchText, placement: .toolbar, prompt: "Search users...")
        .accessibilityLabel("Search users")
        .accessibilityHint("Enter text to search for users by email")
        .task {
            await fetchUsers()
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Menu {
                    Button { selectedFilter = nil } label: { Label("All", systemImage: "person.3.fill") }
                    Button { selectedFilter = .admin } label: { Label("Fleet Managers", systemImage: "shield.fill") }
                    Button { selectedFilter = .driver } label: { Label("Drivers", systemImage: "car.fill") }
                    Button { selectedFilter = .maintainer } label: { Label("Maintenance Personal", systemImage: "wrench.fill") }
                } label: {
                    let isActive = selectedFilter != nil
                    
                    HStack(spacing: 6) {
                        Image(systemName: "line.3.horizontal.decrease")
                            .font(.system(size: 14, weight: .semibold))
                        Text(currentFilterName)
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(isActive ? .white : .purple)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(isActive ? Color.purple : Color.purple.opacity(0.1))
                    .clipShape(Capsule())
                }
                .tint(.purple)
                .accessibilityLabel("Filter users")
                .accessibilityHint("Double tap to filter users by role. Currently showing \(currentFilterName)")
            }
            
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: {
                    showingCreateUser = true
                }) {
                    Image(systemName: "plus")
                        .foregroundStyle(.purple)
                }
                .accessibilityLabel("Add User")
                .accessibilityHint("Double tap to create a new user")
            }
        }
        .sheet(isPresented: $showingCreateUser, onDismiss: {
            Task {
                await fetchUsers()
            }
        }) {
            NavigationView {
                CreateUserView()
            }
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
}

#Preview {
    NavigationView {
        AdminUsersView()
    }
}
