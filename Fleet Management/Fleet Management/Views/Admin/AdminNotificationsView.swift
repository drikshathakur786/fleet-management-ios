//
//  AdminNotificationsView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 14/01/26.
//

import SwiftUI

struct AdminNotificationsView: View {
    @StateObject private var viewModel = NotificationViewModel.shared
    @StateObject private var userViewModel = AdminViewModel.shared
    @State private var selectedFilter = 0
    
    var filteredNotifications: [Notification] {
        switch selectedFilter {
        case 1:
            return viewModel.unreadNotifications
        case 2:
            return viewModel.geofenceViolations
        default:
            return viewModel.notifications
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            if viewModel.isLoading {
                LoadingStateView(message: "Loading notifications...")
            } else if filteredNotifications.isEmpty {
                EmptyStateView(
                    icon: "bell.slash.fill",
                    title: "No notifications",
                    message: emptyStateMessage
                )
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(filteredNotifications) { notification in
                            NotificationCard(notification: notification) {
                                Task {
                                    await viewModel.markAsRead(notification)
                                }
                            }
                        }
                    }
                    .padding()
                }
                .refreshable {
                    await viewModel.fetchNotifications()
                }
            }
        }
        .background(Color(UIColor.systemGroupedBackground))
        .task {
            await viewModel.fetchNotifications()
            await viewModel.subscribeToNotifications()
            if userViewModel.users.isEmpty {
                await userViewModel.fetchUsers()
            }
        }
        .onDisappear {
            Task {
                await viewModel.unsubscribe()
            }
        }
        .navigationTitle(currentTitle)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    Button {
                        selectedFilter = 0
                    } label: {
                        Label("All Notifications", systemImage: "tray")
                    }
                    
                    Button {
                        selectedFilter = 1
                    } label: {
                        Label("Unread (\(viewModel.unreadCount))", systemImage: "envelope.badge")
                    }
                    
                    Button {
                        selectedFilter = 2
                    } label: {
                        Label("Violations", systemImage: "exclamationmark.triangle")
                    }
                } label: {
                    let isActive = selectedFilter != 0
                    
                    Image(systemName: "line.3.horizontal.decrease")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(isActive ? .white : .purple)
                        .frame(width: 36, height: 36)
                        .background(isActive ? Color.purple : Color.purple.opacity(0.1))
                        .clipShape(Circle())
                }
                .tint(.purple)
                .accessibilityLabel("Filter notifications")
                .accessibilityHint("Double tap to filter notifications. Currently showing \(currentTitle)")
            }
            
            ToolbarItem(placement: .navigationBarTrailing) {
                if viewModel.unreadCount > 0 {
                    Button("Mark All Read") {
                        Task {
                            await viewModel.markAllAsRead()
                        }
                    }
                    .font(.subheadline)
                    .foregroundStyle(.purple)
                    .accessibilityLabel("Mark All Read")
                    .accessibilityHint("Double tap to mark all notifications as read")
                }
            }
        }
        .errorAlert(isPresented: $viewModel.showError, message: viewModel.errorMessage)
    }
    
    private var currentTitle: String {
        switch selectedFilter {
        case 1: return "Unread"
        case 2: return "Violations"
        default: return "Notifications"
        }
    }
    
    private var emptyStateMessage: String {
        switch selectedFilter {
        case 1:
            return "You're all caught up!"
        case 2:
            return "No geofence violations"
        default:
            return "No notifications yet"
        }
    }
}

// MARK: - Notification Card
struct NotificationCard: View {
    let notification: Notification
    let onTap: () -> Void
    @ObservedObject private var userViewModel = AdminViewModel.shared
    
    private var driverDisplayName: String? {
        if let name = notification.data?.driverName, !name.isEmpty {
            return name
        }
        guard
            let idString = notification.data?.driverId,
            let id = UUID(uuidString: idString)
        else { return nil }
        
        if let user = userViewModel.users.first(where: { $0.id == id }) {
            if let fullName = user.full_name, !fullName.isEmpty { return fullName }
            if let email = user.email, !email.isEmpty { return email }
            return "No Email"
        }
        return "Driver (\(id.uuidString.prefix(8)))"
    }
    
    private var distanceText: String? {
        guard let distance = notification.data?.distance else { return nil }
        if distance < 1000 { return String(format: "%.0f m", distance) }
        return String(format: "%.2f km", distance / 1000)
    }
    
    private var geofenceMessage: String? {
        guard notification.type == .geofenceViolation else { return nil }
        guard let driver = driverDisplayName else { return nil }
        if let distance = distanceText {
            return "\(driver) has left the designated route by \(distance)."
        }
        return "\(driver) has left the designated route."
    }
    
    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: 12) {
                // Icon
                Image(systemName: notification.type.icon)
                    .font(.title2)
                    .foregroundStyle(iconColor)
                    .frame(width: 40, height: 40)
                    .background(iconColor.opacity(0.1))
                    .clipShape(Circle())
                    .accessibilityHidden(true)
                
                // Content
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(notification.title)
                            .font(.headline)
                            .fontWeight(notification.isRead ? .regular : .bold)
                            .foregroundStyle(.primary)
                        
                        Spacer()
                        
                        Text(notification.timeAgo)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    Text(geofenceMessage ?? notification.message)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                    
                    // Additional info for geofence violations
                    if notification.type == .geofenceViolation,
                       let data = notification.data {
                        HStack(spacing: 16) {
                            if let vehicleNumber = data.vehicleNumber {
                                Label(vehicleNumber, systemImage: "car.fill")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            if let tripNumber = data.tripNumber {
                                Label(tripNumber, systemImage: "map.fill")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            if let driver = driverDisplayName {
                                Label(driver, systemImage: "person.fill")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                        .padding(.top, 4)
                    }
                }
                
                // Unread indicator
                if !notification.isRead {
                    Circle()
                        .fill(Color.purple)
                        .frame(width: 8, height: 8)
                        .accessibilityLabel("Unread")
                }
            }
            .padding()
            .background(notification.isRead ? Color(UIColor.secondarySystemBackground) : Color(UIColor.secondarySystemBackground).opacity(0.8))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(notification.isRead ? Color.clear : Color.purple.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(notification.title). \(geofenceMessage ?? notification.message)\(notification.isRead ? "" : ", unread")")
        .accessibilityHint("Double tap to mark as read")
    }
    
    private var iconColor: Color {
        switch notification.type.color {
        case "red": return .red
        case "orange": return .orange
        case "blue": return .blue
        case "green": return .green
        case "purple": return .purple
        default: return .gray
        }
    }
}

#Preview {
    NavigationView {
        AdminNotificationsView()
            .navigationTitle("Notifications")
    }
}
