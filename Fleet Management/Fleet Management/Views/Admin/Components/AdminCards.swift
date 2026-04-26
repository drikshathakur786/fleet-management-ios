//
//  AdminCards.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 11/01/26.
//

import SwiftUI

// MARK: - Fleet Overview Card
struct FleetOverviewCard: View {
    @ObservedObject var vehicleViewModel: VehicleViewModel
    
    var totalVehicles: Int {
        vehicleViewModel.vehicles.count
    }
    
    var activeVehicles: Int {
        vehicleViewModel.vehicles.filter { $0.status == .inUse }.count
    }
    
    var availableVehicles: Int {
        vehicleViewModel.vehicles.filter { $0.status == .available }.count
    }
    
    var maintenanceVehicles: Int {
        vehicleViewModel.vehicles.filter { $0.status == .maintenance }.count
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "car.fill")
                    .font(.title2)
                    .foregroundStyle(.purple)
                    .accessibilityHidden(true)
                Text("Fleet Overview")
                    .font(.title3)
                    .fontWeight(.bold)
                    .accessibilityHeading(.h2)
            }
            .accessibilityElement(children: .combine)
            
            // 2x2 Grid
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                StatBox(title: "Total Vehicles", value: "\(totalVehicles)", color: .purple, icon: "car.fill")
                StatBox(title: "Active", subtitle: "on trips", value: "\(activeVehicles)", color: .green, icon: "location.fill")
                StatBox(title: "Available", value: "\(availableVehicles)", color: .blue, icon: "checkmark.circle.fill")
                StatBox(title: "Under Maintenance", value: "\(maintenanceVehicles)", color: .orange, icon: "wrench.fill")
            }
        }
        .cardStyle()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Fleet Overview: Total \(totalVehicles), Active \(activeVehicles), Available \(availableVehicles), Under Maintenance \(maintenanceVehicles)")
        .accessibilityHint("Shows fleet statistics")
    }
}

// MARK: - Driver Status Card
struct DriverStatusCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "person.2.fill")
                    .font(.title2)
                    .foregroundStyle(.purple)
                    .accessibilityHidden(true)
                Text("Driver Status")
                    .font(.title3)
                    .fontWeight(.bold)
                    .accessibilityHeading(.h2)
            }
            
            // 1 item in first row
            StatBox(title: "Total Drivers", value: "0", color: .purple, icon: "person.2.fill")
            
            // 2 items in second row
            HStack(spacing: 12) {
                StatusView(title: "On Duty", value: "0", color: .green, icon: "checkmark.circle.fill")
                StatusView(title: "Off Duty", value: "0", color: .gray, icon: "xmark.circle.fill")
            }
        }
        .cardStyle()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Driver Status: Total Drivers, On Duty, Off Duty")
        .accessibilityHint("Shows driver status breakdown")
    }
}

// MARK: - Maintenance Alerts Card
struct MaintenanceAlertsCard: View {
    @ObservedObject var maintenanceViewModel: MaintenanceViewModel
    
    var pendingCount: Int {
        maintenanceViewModel.maintenanceRecords.filter { $0.status == .scheduled }.count
    }
    
    var overdueCount: Int {
        maintenanceViewModel.maintenanceRecords.filter { $0.status == .overdue }.count
    }
    
    var scheduledThisWeek: Int {
        let calendar = Calendar.current
        let now = Date()
        let weekFromNow = calendar.date(byAdding: .day, value: 7, to: now) ?? now
        return maintenanceViewModel.maintenanceRecords.filter {
            $0.status == .scheduled && $0.scheduledDate >= now && $0.scheduledDate <= weekFromNow
        }.count
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "wrench.and.screwdriver.fill")
                    .font(.title2)
                    .foregroundStyle(.purple)
                    .accessibilityHidden(true)
                Text("Maintenance Alerts")
                    .font(.title3)
                    .fontWeight(.bold)
                    .accessibilityHeading(.h2)
            }
            
            // 1 item in first row
            StatBox(title: "Pending", value: "\(pendingCount)", color: .orange, icon: "clock.fill")
            
            // 2 items in second row
            HStack(spacing: 12) {
                StatusView(title: "Overdue", subtitle: "urgent", value: "\(overdueCount)", color: .red, icon: "exclamationmark.triangle.fill")
                StatusView(title: "Scheduled", subtitle: "This Week", value: "\(scheduledThisWeek)", color: .blue, icon: "calendar.circle.fill")
            }
        }
        .cardStyle()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Maintenance Alerts: Pending \(pendingCount), Overdue \(overdueCount), Scheduled This Week \(scheduledThisWeek)")
        .accessibilityHint("Shows maintenance alerts and scheduled tasks")
    }
}

// MARK: - Reported Issues Card
struct ReportedIssuesCard: View {
    @ObservedObject var maintenanceViewModel: MaintenanceViewModel
    
    var reportedIssuesCount: Int {
        maintenanceViewModel.getReportedIssues().count
    }
    
    var driverReportsCount: Int {
        maintenanceViewModel.getIssuesReportedByDrivers().count
    }
    
    var maintainerReportsCount: Int {
        maintenanceViewModel.getIssuesReportedByMaintainers().count
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "exclamationmark.bubble.fill")
                    .font(.title2)
                    .foregroundStyle(.purple)
                    .accessibilityHidden(true)
                Text("Reported Issues")
                    .font(.title3)
                    .fontWeight(.bold)
                    .accessibilityHeading(.h2)
            }
            
            // 1 item in first row
            StatBox(title: "Total Reported", value: "\(reportedIssuesCount)", color: .purple, icon: "exclamationmark.bubble.fill")
            
            // 2 items in second row
            HStack(spacing: 12) {
                StatusView(title: "By Drivers", value: "\(driverReportsCount)", color: .blue, icon: "person.fill")
                StatusView(title: "By Maintenance Personal", value: "\(maintainerReportsCount)", color: .orange, icon: "wrench.fill")
            }
        }
        .cardStyle()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Reported Issues: Total \(reportedIssuesCount), By Drivers \(driverReportsCount), By Maintenance Personal \(maintainerReportsCount)")
        .accessibilityHint("Shows reported issues breakdown")
    }
}

// MARK: - Today's Trips Card
struct TodaysTripsCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "map.fill")
                    .font(.title2)
                    .foregroundStyle(.purple)
                    .accessibilityHidden(true)
                Text("Today's Trips")
                    .font(.title3)
                    .fontWeight(.bold)
                    .accessibilityHeading(.h2)
            }
            
            // 2x2 Grid
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                StatBox(title: "Completed", value: "0", color: .green, icon: "checkmark.circle.fill")
                StatBox(title: "In Progress", value: "0", color: .blue, icon: "arrow.right.circle.fill")
                StatBox(title: "Scheduled", value: "0", color: .orange, icon: "clock.fill")
                StatBox(title: "Cancelled", value: "0", color: .red, icon: "xmark.circle.fill")
            }
        }
        .cardStyle()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Today's Trips: Completed, In Progress, Scheduled, Cancelled")
        .accessibilityHint("Shows today's trip activity")
    }
}
