//
//  AdminIssuesView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 16/01/26.
//

import SwiftUI

struct AdminIssuesView: View {
    @StateObject private var notificationViewModel = NotificationViewModel.shared
    @StateObject private var userViewModel = AdminViewModel.shared
    @StateObject private var maintenanceViewModel = MaintenanceViewModel.shared
    @StateObject private var vehicleViewModel = VehicleViewModel.shared
    @State private var selectedSegment = 0
    @State private var selectedFilter = 0
    
    var filteredGeofenceNotifications: [Notification] {
        let geofenceNotifications = notificationViewModel.geofenceViolations
        switch selectedFilter {
        case 1:
            return geofenceNotifications.filter { !$0.isRead }
        default:
            return geofenceNotifications
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Segmented Control
            Picker("Issue Type", selection: $selectedSegment) {
                Text("Geofence Alerts")
                    .tag(0)
                Text("Driver Issues")
                    .tag(1)
            }
            .pickerStyle(.segmented)
            .padding()
            .accessibilityLabel("Issue Type")
            .accessibilityHint("Select between Geofence Alerts and Driver Issues")
            
            // Content based on selection
            if selectedSegment == 0 {
                // Geofence Alerts
                GeofenceAlertsView(
                    viewModel: notificationViewModel,
                    filteredNotifications: filteredGeofenceNotifications,
                    selectedFilter: $selectedFilter
                )
            } else {
                // Driver Issues
                DriverIssuesView(
                    maintenanceViewModel: maintenanceViewModel,
                    vehicleViewModel: vehicleViewModel,
                    userViewModel: userViewModel
                )
            }
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Issues")
        .task {
            await notificationViewModel.fetchNotifications()
            await notificationViewModel.subscribeToNotifications()
            await userViewModel.fetchUsers()
            await maintenanceViewModel.fetchMaintenanceRecords()
            await vehicleViewModel.fetchVehicles()
        }
        .onDisappear {
            Task {
                await notificationViewModel.unsubscribe()
            }
        }
    }
}

// MARK: - Geofence Alerts View
struct GeofenceAlertsView: View {
    @ObservedObject var viewModel: NotificationViewModel
    let filteredNotifications: [Notification]
    @Binding var selectedFilter: Int
    
    var body: some View {
        VStack(spacing: 0) {
            if viewModel.isLoading {
                LoadingStateView(message: "Loading alerts...")
            } else if filteredNotifications.isEmpty {
                EmptyStateView(
                    icon: "location.slash.fill",
                    title: "No Geofence Alerts",
                    message: selectedFilter == 1 ? "All alerts have been read" : "No geofence violations detected"
                )
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(filteredNotifications) { notification in
                            GeofenceAlertCard(notification: notification) {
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
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    Button {
                        selectedFilter = 0
                    } label: {
                        Label("All Alerts", systemImage: "list.bullet")
                    }
                    
                    Button {
                        selectedFilter = 1
                    } label: {
                        Label("Unread (\(viewModel.unreadCount))", systemImage: "envelope.badge.fill")
                    }
                } label: {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                        .font(.title3)
                        .foregroundStyle(.purple)
                }
                .tint(.purple)
                .accessibilityLabel("Filter alerts")
                .accessibilityHint("Double tap to filter geofence alerts by read status")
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
                    .accessibilityHint("Double tap to mark all geofence alerts as read")
                }
            }
        }
        .errorAlert(isPresented: $viewModel.showError, message: viewModel.errorMessage)
    }
}

// MARK: - Driver Issues View
struct DriverIssuesView: View {
    @ObservedObject var maintenanceViewModel: MaintenanceViewModel
    @ObservedObject var vehicleViewModel: VehicleViewModel
    @ObservedObject var userViewModel: AdminViewModel
    @State private var selectedStatusFilter: StatusFilter = .all
    @State private var selectedIssue: MaintenanceRecord?
    
    enum StatusFilter: String, CaseIterable {
        case all = "All"
        case scheduled = "Pending Review"
        case inProgress = "In Progress"
        case completed = "Completed"
        case overdue = "Overdue"
    }
    
    var driverReportedIssues: [MaintenanceRecord] {
        maintenanceViewModel.getIssuesReportedByDrivers()
    }
    
    var filteredIssues: [MaintenanceRecord] {
        let issues = driverReportedIssues
        switch selectedStatusFilter {
        case .all:
            return issues
        case .scheduled:
            return issues.filter { $0.status == .scheduled }
        case .inProgress:
            return issues.filter { $0.status == .inProgress }
        case .completed:
            return issues.filter { $0.status == .completed }
        case .overdue:
            return issues.filter { $0.status == .overdue }
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            if maintenanceViewModel.isLoading {
                LoadingStateView(message: "Loading driver issues...")
            } else if filteredIssues.isEmpty {
                EmptyStateView(
                    icon: "checkmark.shield.fill",
                    title: selectedStatusFilter == .all ? "No Driver Issues" : "No \(selectedStatusFilter.rawValue) Issues",
                    message: selectedStatusFilter == .all ? "No issues have been reported by drivers" : "No \(selectedStatusFilter.rawValue.lowercased()) issues found"
                )
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(filteredIssues) { issue in
                            DriverIssueCard(
                                issue: issue,
                                vehicle: vehicleViewModel.vehicles.first(where: { $0.id == issue.vehicleId }),
                                userViewModel: userViewModel
                            ) {
                                selectedIssue = issue
                            }
                        }
                    }
                    .padding()
                }
                .refreshable {
                    await maintenanceViewModel.fetchMaintenanceRecords()
                    await vehicleViewModel.fetchVehicles()
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    ForEach(StatusFilter.allCases, id: \.self) { filter in
                        Button {
                            selectedStatusFilter = filter
                        } label: {
                            Label(filter.rawValue, systemImage: filter == selectedStatusFilter ? "checkmark" : "")
                        }
                    }
                } label: {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                        .font(.title3)
                        .foregroundStyle(.purple)
                }
                .tint(.purple)
                .accessibilityLabel("Filter driver issues")
                .accessibilityHint("Double tap to filter issues by status")
            }
        }
        .sheet(item: $selectedIssue) { issue in
            NavigationView {
                AdminMaintenanceDetailView(record: issue)
            }
        }
        .errorAlert(isPresented: $maintenanceViewModel.showError, message: maintenanceViewModel.errorMessage)
    }
}

// MARK: - Driver Issue Card
struct DriverIssueCard: View {
    let issue: MaintenanceRecord
    let vehicle: Vehicle?
    @ObservedObject var userViewModel: AdminViewModel
    let onTap: () -> Void
    
    private var driverDisplayName: String {
        guard let reportedBy = issue.reportedBy else {
            return "Unknown Driver"
        }
        
        if let user = userViewModel.users.first(where: { $0.id == reportedBy }) {
            if let fullName = user.full_name, !fullName.isEmpty {
                return fullName
            }
            if let email = user.email, !email.isEmpty {
                return email
            }
            return "No Email"
        }
        return "Driver (\(reportedBy.uuidString.prefix(8)))"
    }
    
    private var statusColor: Color {
        switch issue.status {
        case .scheduled: return .orange
        case .inProgress: return .blue
        case .completed: return .green
        case .overdue: return .red
        case .deferred: return .gray
        }
    }
    
    private var statusText: String {
        switch issue.status {
        case .scheduled: return "Pending Review"
        case .inProgress: return "In Progress"
        case .completed: return "Completed"
        case .overdue: return "Overdue"
        case .deferred: return "Deferred"
        }
    }
    
    private var maintenanceTypeIcon: String {
        switch issue.maintenanceType {
        case .routine: return "wrench.and.screwdriver.fill"
        case .repair: return "hammer.fill"
        case .inspection: return "magnifyingglass.circle.fill"
        case .emergency: return "exclamationmark.triangle.fill"
        }
    }
    
    private var timeAgo: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: issue.createdAt, relativeTo: Date())
    }
    
    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: 12) {
                // Icon
                Image(systemName: maintenanceTypeIcon)
                    .font(.title2)
                    .foregroundStyle(statusColor)
                    .frame(width: 40, height: 40)
                    .background(statusColor.opacity(0.1))
                    .clipShape(Circle())
                    .accessibilityHidden(true)
                
                // Content
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(issue.title)
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundStyle(.primary)
                        
                        Spacer()
                        
                        Text(timeAgo)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    // Driver info
                    HStack(spacing: 4) {
                        Image(systemName: "person.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                        Text("Reported by \(driverDisplayName)")
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                    }
                    
                    // Vehicle info
                    if let vehicle = vehicle {
                        HStack(spacing: 4) {
                            Image(systemName: "car.fill")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .accessibilityHidden(true)
                            Text("\(vehicle.vehicleNumber) - \(vehicle.make) \(vehicle.model)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    // Description preview
                    if let description = issue.description, !description.isEmpty {
                        Text(description)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                    
                    // Status badge and type
                    HStack(spacing: 12) {
                        Text(statusText)
                            .font(.caption)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(statusColor.opacity(0.15))
                            .foregroundColor(statusColor)
                            .clipShape(Capsule())
                            .accessibilityLabel("Status: \(statusText)")
                        
                        Text(issue.maintenanceType.displayName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        
                        Spacer()
                        
                        HStack(spacing: 4) {
                            Image(systemName: "calendar")
                                .font(.caption2)
                                .accessibilityHidden(true)
                            Text(issue.scheduledDate, style: .date)
                                .font(.caption)
                        }
                        .foregroundStyle(.secondary)
                    }
                    .padding(.top, 4)
                }
            }
            .padding()
            .background(Color(UIColor.secondarySystemBackground))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(statusColor.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Driver Issue: \(issue.title), reported by \(driverDisplayName), status \(statusText), \(issue.maintenanceType.displayName)")
        .accessibilityHint("Double tap to view issue details")
    }
}

// MARK: - Geofence Alert Card (Improved Styling)
struct GeofenceAlertCard: View {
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
                // Icon - Simpler SF Symbol
                Image(systemName: "location.fill")
                    .font(.title2)
                    .foregroundStyle(.red)
                    .frame(width: 40, height: 40)
                    .background(.red.opacity(0.1))
                    .clipShape(Circle())
                    .accessibilityHidden(true)
                
                // Content
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(notification.title)
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundStyle(.primary)
                        
                        Spacer()
                        
                        Text(notification.timeAgo)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    Text(geofenceMessage ?? notification.message)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                    
                    // Additional info for geofence violations
                    if let data = notification.data {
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
            .background(Color(UIColor.secondarySystemBackground))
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
}

#Preview {
    NavigationView {
        AdminIssuesView()
    }
}
