//
//  DriverHomeView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 13/01/26.
//

import SwiftUI
import UIKit

struct DriverHomeView: View {
    @StateObject private var tripViewModel = TripViewModel.shared
    @StateObject private var vehicleViewModel = VehicleViewModel.shared
    @StateObject private var maintenanceViewModel = MaintenanceViewModel.shared
    @State private var showingReportIssue = false
    @State private var showingTripDetail: Trip?
    @State private var showNotifications = false
    @State private var navigateToTrips = false
    @State private var showingSOSAlert = false
    @Binding var selectedTab: Int // Use binding for navigation
    
    private var todaysTrips: [Trip] {
        tripViewModel.filterTrips(today: true)
    }
    
    private var assignedVehicle: Vehicle? {
        guard let currentTrip = tripViewModel.currentTrip else { return nil }
        return vehicleViewModel.vehicles.first { $0.id == currentTrip.vehicleId }
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Greeting Header
                    GreetingHeader(role: "Driver", subtitle: "Ready for your trips")
                        .accessibilityElement(children: .combine)
                
                // Active Trip Banner (only when trip is in progress)
                if let activeTrip = tripViewModel.currentTrip {
                    ActiveTripBanner(trip: activeTrip) {
                        showingTripDetail = activeTrip
                    }
                }
                
                // Assigned Vehicle Card
                if let vehicle = assignedVehicle {
                    AssignedVehicleCard(vehicle: vehicle)
                } else if !todaysTrips.isEmpty {
                    // Show vehicle for first scheduled trip
                    if let firstTrip = todaysTrips.first(where: { $0.status == .scheduled }),
                       let vehicle = vehicleViewModel.vehicles.first(where: { $0.id == firstTrip.vehicleId }) {
                        AssignedVehicleCard(vehicle: vehicle)
                    }
                }
                
                // Quick Action Buttons
                QuickActionButtons(
                    onStartTrip: {
                        if let nextTrip = todaysTrips.first(where: { $0.status == .scheduled }) {
                            showingTripDetail = nextTrip
                        }
                    },
                    onReportIssue: {
                        showingReportIssue = true
                    },
                    onViewHistory: {
                        // Reset search
                        tripViewModel.searchText = ""
                        // Set filter to "All" time
                        tripViewModel.filterSegment = 2
                        // Set filter to "Completed" status to show history
                        tripViewModel.filterStatus = .completed
                        // Navigate to Trips tab
                        selectedTab = 1
                    },
                    onContactAdmin: {
                        handleSOS()
                    }
                )
                
                // Today's Schedule
                TodaysScheduleCard(
                    trips: Array(todaysTrips.prefix(5)),
                    onTripTap: { trip in
                        showingTripDetail = trip
                    }
                )
                
                // Recent Trips Summary
                RecentTripsSummaryCard(
                    completedCount: tripViewModel.trips.filter { $0.status == .completed }.count,
                    totalDistance: calculateTotalDistance()
                )
            }
            .padding()
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await tripViewModel.fetchMyTrips()
            await tripViewModel.fetchCurrentTrip()
            await vehicleViewModel.fetchVehicles()
        }
        .refreshable {
            await tripViewModel.fetchMyTrips()
            await tripViewModel.fetchCurrentTrip()
            await vehicleViewModel.fetchVehicles()
        }
        .sheet(isPresented: $showingReportIssue) {
            ReportIssueView()
        }
        .sheet(item: $showingTripDetail, onDismiss: {
            Task {
                await tripViewModel.fetchMyTrips()
                await tripViewModel.fetchCurrentTrip()
            }
        }) { trip in
            TripDetailView(trip: trip)
        }
        .alert("SOS Alert Sent", isPresented: $showingSOSAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your SOS alert has been sent to administrators. The phone dialer is now opening.")
        }
        .errorAlert(isPresented: $maintenanceViewModel.showError, message: maintenanceViewModel.errorMessage)
        }
    }
    
    private func calculateTotalDistance() -> Decimal {
        tripViewModel.trips
            .filter { $0.status == .completed }
            .compactMap { $0.distanceKm }
            .reduce(0, +)
    }
    
    private func handleSOS() {
        Task {
            // Create SOS alert in database
            let success = await maintenanceViewModel.reportSOS()
            
            await MainActor.run {
                if success {
                    // Open phone dialer
                    if let phoneURL = URL(string: "tel://") {
                        if UIApplication.shared.canOpenURL(phoneURL) {
                            UIApplication.shared.open(phoneURL, options: [:], completionHandler: nil)
                        }
                    }
                    // Show confirmation alert
                    showingSOSAlert = true
                }
                // If SOS creation failed, error alert will be shown via maintenanceViewModel.showError
            }
        }
    }
}

// MARK: - Active Trip Banner
struct ActiveTripBanner: View {
    let trip: Trip
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(systemName: "location.fill")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .padding(12)
                    .background(Circle().fill(.blue))
                    .accessibilityHidden(true)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Trip in Progress")
                        .font(.headline)
                        .foregroundColor(.primary)
                        .accessibilityHeading(.h2)
                    
                    HStack {
                        Text(trip.startLocation)
                        Image(systemName: "arrow.right")
                            .accessibilityHidden(true)
                        Text(trip.endLocation)
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .padding()
            .background(Color.blue.opacity(0.1))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.blue, lineWidth: 2)
            )
        }
        .accessibilityLabel("Trip in progress: from \(trip.startLocation) to \(trip.endLocation)")
        .accessibilityHint("Double tap to view trip details")
    }
}

// MARK: - Assigned Vehicle Card
struct AssignedVehicleCard: View {
    let vehicle: Vehicle
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "car.fill")
                    .foregroundStyle(.purple)
                    .accessibilityHidden(true)
                Text("Assigned Vehicle")
                    .font(.headline)
                    .accessibilityHeading(.h2)
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("\(vehicle.make) \(vehicle.model)")
                        .font(.title3)
                        .fontWeight(.semibold)
                    Spacer()
                    Text(vehicle.vehicleNumber)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Vehicle: \(vehicle.make) \(vehicle.model), number \(vehicle.vehicleNumber)")
                
                Divider()
                    .accessibilityHidden(true)
                
                HStack(spacing: 20) {
                    VehicleInfoItem(icon: "gauge", label: "Mileage", value: "\(vehicle.mileage) km")
                    VehicleInfoItem(icon: "number.square", label: "Plate", value: vehicle.licensePlate)
                    if let capacity = vehicle.capacity {
                        VehicleInfoItem(icon: "person.2", label: "Seats", value: "\(capacity)")
                    }
                }
            }
            .padding()
            .background(Color(UIColor.tertiarySystemBackground))
            .cornerRadius(10)
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Assigned Vehicle: \(vehicle.make) \(vehicle.model), number \(vehicle.vehicleNumber), mileage \(vehicle.mileage) kilometers, license plate \(vehicle.licensePlate)\(vehicle.capacity != nil ? ", capacity \(vehicle.capacity!) seats" : "")")
    }
}

struct VehicleInfoItem: View {
    let icon: String
    let label: String
    let value: String
    
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(value)
                .font(.caption)
                .fontWeight(.medium)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
    }
}

// MARK: - Quick Action Buttons
struct QuickActionButtons: View {
    let onStartTrip: () -> Void
    let onReportIssue: () -> Void
    let onViewHistory: () -> Void
    let onContactAdmin: () -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "bolt.fill")
                    .foregroundStyle(.purple)
                    .accessibilityHidden(true)
                Text("Quick Actions")
                    .font(.headline)
                    .accessibilityHeading(.h2)
                Spacer()
            }
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                QuickActionButton(
                    icon: "play.fill",
                    title: "Start Trip",
                    color: .green,
                    action: onStartTrip
                )
                
                QuickActionButton(
                    icon: "exclamationmark.triangle.fill",
                    title: "Report Issue",
                    color: .orange,
                    action: onReportIssue
                )
                
                QuickActionButton(
                    icon: "clock.arrow.circlepath",
                    title: "View History",
                    color: .blue,
                    action: onViewHistory
                )
                
                QuickActionButton(
                    icon: "exclamationmark.triangle.fill",
                    title: "SOS",
                    color: .red,
                    action: onContactAdmin
                )
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
    }
}

struct QuickActionButton: View {
    let icon: String
    let title: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(.white)
                    .frame(width: 50, height: 50)
                    .background(color)
                    .clipShape(Circle())
                    .accessibilityHidden(true)
                
                Text(title)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Color(UIColor.tertiarySystemBackground))
            .cornerRadius(10)
        }
        .accessibilityLabel(title)
        .accessibilityHint("Double tap to \(title.lowercased())")
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Today's Schedule Card
struct TodaysScheduleCard: View {
    let trips: [Trip]
    let onTripTap: (Trip) -> Void
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "calendar")
                    .foregroundStyle(.purple)
                    .accessibilityHidden(true)
                Text("Today's Schedule")
                    .font(.headline)
                    .accessibilityHeading(.h2)
                Spacer()
                Text("\(trips.count) trips")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Today's Schedule, \(trips.count) trips")
            
            if trips.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "calendar.badge.clock")
                        .font(.system(size: 40))
                        .foregroundStyle(.purple.opacity(0.3))
                        .accessibilityHidden(true)
                    Text("No trips scheduled for today")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 30)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("No trips scheduled for today")
            } else {
                VStack(spacing: 8) {
                    ForEach(trips) { trip in
                        TripRowItem(trip: trip, onTap: {
                            onTripTap(trip)
                        })
                    }
                }
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
    }
}

struct TripRowItem: View {
    let trip: Trip
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // Time
                VStack(alignment: .leading, spacing: 2) {
                    Text(formatTime(trip.scheduledStart))
                        .font(.caption)
                        .fontWeight(.semibold)
                }
                .frame(width: 50, alignment: .leading)
                
                // Route
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 4) {
                        Text(trip.startLocation)
                            .lineLimit(1)
                        Image(systemName: "arrow.right")
                            .font(.caption2)
                            .accessibilityHidden(true)
                        Text(trip.endLocation)
                            .lineLimit(1)
                    }
                    .font(.subheadline)
                    .fontWeight(.medium)
                    
                    if let purpose = trip.purpose {
                        Text(purpose)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                
                Spacer()
                
                // Status Badge
                Text(trip.status.displayName)
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(statusColor(trip.status))
                    .cornerRadius(6)
                    .accessibilityLabel("Status: \(trip.status.displayName)")
            }
            .padding(12)
            .background(Color(UIColor.tertiarySystemBackground))
            .cornerRadius(10)
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityLabel("Trip at \(formatTime(trip.scheduledStart)): from \(trip.startLocation) to \(trip.endLocation), status \(trip.status.displayName)")
        .accessibilityHint("Double tap to view trip details")
    }
    
    private func statusColor(_ status: TripStatus) -> Color {
        switch status {
        case .scheduled: return .orange
        case .inProgress: return .blue
        case .completed: return .green
        case .cancelled: return .red
        }
    }
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Recent Trips Summary Card
struct RecentTripsSummaryCard: View {
    let completedCount: Int
    let totalDistance: Decimal
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "chart.bar.fill")
                    .foregroundStyle(.purple)
                    .accessibilityHidden(true)
                Text("Summary")
                    .font(.headline)
                    .accessibilityHeading(.h2)
                Spacer()
            }
            
            HStack(spacing: 20) {
                StatBoxDriver(
                    title: "Completed Trips",
                    value: "\(completedCount)",
                    icon: "checkmark.circle.fill",
                    color: .green
                )
                
                StatBoxDriver(
                    title: "Total Distance",
                    value: "\(totalDistance) km",
                    icon: "location.fill",
                    color: .blue
                )
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Summary: \(completedCount) completed trips, total distance \(totalDistance) kilometers")
        .accessibilityHint("Shows trip summary statistics")
    }
}

struct StatBoxDriver: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .font(.title3)
                .accessibilityHidden(true)
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
            
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(UIColor.tertiarySystemBackground))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(value)")
    }
}

#Preview {
    NavigationView {
        DriverHomeView(selectedTab: .constant(0))
    }
}
