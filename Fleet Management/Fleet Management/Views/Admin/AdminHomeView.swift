//
//  AdminHomeView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 08/01/26.
//

import SwiftUI

struct AdminHomeView: View {
    @StateObject private var vehicleViewModel = VehicleViewModel.shared
    @StateObject private var maintenanceViewModel = MaintenanceViewModel.shared
    @StateObject private var adminViewModel = AdminViewModel.shared
    @StateObject private var tripViewModel = TripViewModel.shared
    @State private var showNotifications = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Header Section
                    GreetingHeader(role: "Fleet Manager", subtitle: "Let's track your fleet")
                        .accessibilityElement(children: .combine)
                    
                    // Main Hero Card: Fleet Overview
                    HeroFleetCard(vehicleViewModel: vehicleViewModel, tripViewModel: tripViewModel)
                        .padding(.horizontal)
                    
                    // Secondary Cards
                    VStack(spacing: 16) {
                        NativeDriverStatusCard(adminViewModel: adminViewModel, tripViewModel: tripViewModel)
                        NativeMaintenanceCard(maintenanceViewModel: maintenanceViewModel)
                        NativeReportedIssuesCard(maintenanceViewModel: maintenanceViewModel)
                        NativeTripCard()
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 40)
                    .accessibilityElement(children: .contain)
                }
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
            .task {
                await vehicleViewModel.fetchVehicles()
                await maintenanceViewModel.fetchMaintenanceRecords()
                await adminViewModel.fetchUsers() 
                await tripViewModel.fetchAllTrips()
            }
        }
    }
}

// MARK: - Modern Native Components

/// High-impact hero card for primary stats
private struct HeroFleetCard: View {
    @ObservedObject var vehicleViewModel: VehicleViewModel
    @ObservedObject var tripViewModel: TripViewModel
    
    var totalVehicles: Int { vehicleViewModel.vehicles.count }
    
    // Active vehicles are those with active trips (in_progress) OR status is .inUse
    var activeVehicles: Int {
        let vehiclesOnTrips = Set(tripViewModel.trips.filter { $0.status == .inProgress }.map { $0.vehicleId })
        let vehiclesWithActiveTrips = vehicleViewModel.vehicles.filter { vehiclesOnTrips.contains($0.id) }
        let vehiclesWithInUseStatus = vehicleViewModel.vehicles.filter { $0.status == .inUse }
        // Combine both sets (vehicles on trips OR vehicles with inUse status)
        let allActiveVehicleIds = Set(vehiclesWithActiveTrips.map { $0.id }).union(Set(vehiclesWithInUseStatus.map { $0.id }))
        return allActiveVehicleIds.count
    }
    
    var availableVehicles: Int { vehicleViewModel.vehicles.filter { $0.status == .available }.count }
    var maintenanceVehicles: Int { vehicleViewModel.vehicles.filter { $0.status == .maintenance }.count }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Fleet Overview")
                        .font(.headline)
                        .foregroundStyle(.white.opacity(0.9))
                        .accessibilityHeading(.h2)
                    Text("Live Status")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.7))
                        .textCase(.uppercase)
                }
                Spacer()
                Image(systemName: "car.circle.fill")
                    .font(.largeTitle)
                    .foregroundStyle(.white.opacity(0.9))
                    .accessibilityHidden(true)
            }
            
            HStack(spacing: 20) {
                HeroStatItem(title: "Total", value: "\(totalVehicles)")
                Divider().overlay(.white.opacity(0.3))
                    .accessibilityHidden(true)
                HeroStatItem(title: "Active", value: "\(activeVehicles)")
                Divider().overlay(.white.opacity(0.3))
                    .accessibilityHidden(true)
                HeroStatItem(title: "Available", value: "\(availableVehicles)")
            }
        }
        .padding(24)
        .background(Color.purple)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: Color.purple.opacity(0.3), radius: 15, x: 0, y: 10)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Fleet Overview: Total \(totalVehicles), Active \(activeVehicles), Available \(availableVehicles)")
        .accessibilityHint("Shows current fleet status with total, active, and available vehicles")
    }
}

private struct HeroStatItem: View {
    let title: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundStyle(.white)
            Text(title)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundStyle(.white.opacity(0.8))
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)")
        .accessibilityHint("Fleet statistic showing \(title.lowercased()) vehicles")
    }
}

/// Standard native card styling
private struct NativeCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(20)
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            // Subtle shadow for lift
            .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 4)
    }
}

private extension View {
    func nativeCardStyle() -> some View {
        self.modifier(NativeCardModifier())
    }
}

private struct NativeDriverStatusCard: View {
    @ObservedObject var adminViewModel: AdminViewModel
    @ObservedObject var tripViewModel: TripViewModel
    
    var totalDrivers: Int {
        adminViewModel.users.filter { $0.role == "driver" }.count
    }
    
    var onDutyDrivers: Int {
        // A driver is 'On Duty' if they have an active trip (status = in_progress)
        let activeDriverIds = Set(tripViewModel.trips.filter { $0.status == .inProgress }.map { $0.driverId })
        return activeDriverIds.count
    }
    
    var offDutyDrivers: Int {
        max(0, totalDrivers - onDutyDrivers)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Driver Status", systemImage: "person.2.fill")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.primary)
                .accessibilityHeading(.h2)
            
            HStack(spacing: 12) {
                AdminStatusBadge(title: "Total", value: "\(totalDrivers)", color: .purple)
                AdminStatusBadge(title: "On Duty", value: "\(onDutyDrivers)", color: .green)
                AdminStatusBadge(title: "Off Duty", value: "\(offDutyDrivers)", color: .gray)
            }
        }
        .nativeCardStyle()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Driver Status: Total \(totalDrivers), On Duty \(onDutyDrivers), Off Duty \(offDutyDrivers)")
        .accessibilityHint("Shows current driver status breakdown")
    }
}

private struct NativeMaintenanceCard: View {
    @ObservedObject var maintenanceViewModel: MaintenanceViewModel
    
    var pendingCount: Int { maintenanceViewModel.maintenanceRecords.filter { $0.status == .scheduled }.count }
    var overdueCount: Int { maintenanceViewModel.maintenanceRecords.filter { $0.status == .overdue }.count }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("Maintenance", systemImage: "wrench.and.screwdriver.fill")
                    .font(.system(size: 20, weight: .bold))
                    .accessibilityHeading(.h2)
                Spacer()
                if overdueCount > 0 {
                    Text("\(overdueCount) Overdue")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.red))
                        .accessibilityLabel("\(overdueCount) overdue maintenance tasks")
                }
            }
            
            HStack {
                VStack(alignment: .leading) {
                    Text("\(pendingCount)")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    Text("Pending Tasks")
                        .font(.callout)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(pendingCount) pending maintenance tasks")
                Spacer()
                // Mini chart or visual could go here
                Circle()
                    .trim(from: 0, to: 0.7)
                    .stroke(Color.orange, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .frame(width: 50, height: 50)
                    .overlay(Text("\(pendingCount)").font(.subheadline).fontWeight(.bold))
                    .accessibilityHidden(true)
            }
        }
        .nativeCardStyle()
        .accessibilityElement(children: .contain)
    }
}

private struct NativeReportedIssuesCard: View {
    @ObservedObject var maintenanceViewModel: MaintenanceViewModel
    
    var reported: Int { maintenanceViewModel.getReportedIssues().count }
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 6) {
                Text("Reported Issues")
                    .font(.system(size: 20, weight: .bold))
                    .accessibilityHeading(.h2)
                Text("Requires Attention")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            Spacer()
            Text("\(reported)")
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundStyle(reported > 0 ? .red : .green)
        }
        .nativeCardStyle()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Reported Issues: \(reported) issues require attention")
        .accessibilityHint("Shows number of reported issues that need review")
    }
}

private struct NativeTripCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Today's Activity", systemImage: "map.fill")
                .font(.system(size: 20, weight: .bold))
                .accessibilityHeading(.h2)
            
            // Simple list-like rows for trips
            AdminTripRow(label: "Completed", value: "0", color: .green)
            Divider()
                .accessibilityHidden(true)
            AdminTripRow(label: "In Progress", value: "0", color: .blue)
        }
        .nativeCardStyle()
        .accessibilityElement(children: .contain)
    }
}

private struct AdminTripRow: View {
    let label: String
    let value: String
    let color: Color
    
    var body: some View {
        HStack {
            Circle().fill(color).frame(width: 10, height: 10)
                .accessibilityHidden(true)
            Text(label).font(.callout).fontWeight(.semibold)
            Spacer()
            Text(value).font(.title3).fontWeight(.bold).foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
        .accessibilityHint("Trip status showing \(label.lowercased()) trips")
    }
}

private struct AdminStatusBadge: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "circle.fill")
                    .font(.caption2)
                    .fontWeight(.bold)
                    .foregroundStyle(color)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .center)
            
            Text(value)
                .font(.title)
                .fontWeight(.bold)
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .padding(.horizontal, 8)
        .background(Color(UIColor.systemBackground))
        .cornerRadius(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)")
        .accessibilityHint("Driver status badge showing \(title.lowercased()) count")
    }
}

#Preview {
    AdminHomeView()
}
