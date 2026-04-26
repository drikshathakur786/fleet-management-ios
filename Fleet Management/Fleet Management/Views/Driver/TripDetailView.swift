//
//  TripDetailView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 13/01/26.
//

import SwiftUI
import MapKit
import CoreLocation

struct TripDetailView: View {
    @StateObject private var tripViewModel = TripViewModel.shared
    @StateObject private var vehicleViewModel = VehicleViewModel.shared
    @StateObject private var geofenceViewModel = GeofenceViewModel.shared
    @StateObject private var locationManager = LocationManager.shared
    @Environment(\.dismiss) var dismiss
    @State private var showingCompleteSheet = false
    @State private var completionDistance = ""
    @State private var completionNotes = ""
    @State private var showingStartSuccess = false
    @State private var showingLocationPermission = false
    
    let trip: Trip
    
    private var vehicle: Vehicle? {
        vehicleViewModel.vehicles.first { $0.id == trip.vehicleId }
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Trip Header
                    TripHeaderSection(trip: trip)
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("Trip \(trip.tripNumber), status \(trip.status.displayName)")
                    
                    // Map View
                    if trip.startCoordinate != nil && trip.endCoordinate != nil {
                        RouteMapView(trip: trip)
                            .frame(height: 250)
                            .cornerRadius(12)
                            .padding(.horizontal)
                            .accessibilityLabel("Route map from \(trip.startLocation) to \(trip.endLocation)")
                            .accessibilityHint("Double tap to open route in Maps app")
                    }
                    
                    // Route Information
                    RouteSection(trip: trip)
                    
                    // Vehicle Information
                    if let vehicle = vehicle {
                        VehicleDetailSection(vehicle: vehicle)
                    }
                    
                    // Time Information
                    TimeSection(trip: trip)
                    
                    // Additional Details
                    if let purpose = trip.purpose, !purpose.isEmpty {
                        DetailSection(title: "Purpose", icon: "doc.text", content: purpose)
                    }
                    
                    if let notes = trip.notes, !notes.isEmpty {
                        DetailSection(title: "Notes", icon: "note.text", content: notes)
                    }
                    
                    // Geofencing Status (for in-progress trips)
                    if trip.status == .inProgress {
                        GeofencingStatusSection(
                            isTracking: geofenceViewModel.isTracking,
                            isWithinGeofence: geofenceViewModel.isWithinGeofence,
                            lastViolationTime: geofenceViewModel.lastViolationTime
                        )
                    }
                    
                    // Distance Information (for completed trips)
                    if trip.status == .completed, let distance = trip.distanceKm {
                        DistanceSection(distance: distance, duration: trip.duration)
                    }
                    
                    // Action Buttons
                    if trip.status == .scheduled {
                        // Check location permission before allowing start
                        if locationManager.authorizationStatus == .authorizedAlways || locationManager.authorizationStatus == .authorizedWhenInUse {
                            StartTripButton {
                                Task {
                                    let success = await tripViewModel.startTrip(trip)
                                    if success {
                                        showingStartSuccess = true
                                    }
                                }
                            }
                        } else {
                            Button(action: {
                                showingLocationPermission = true
                            }) {
                                HStack {
                                    Image(systemName: "location.fill")
                                        .accessibilityHidden(true)
                                    Text("Enable Location to Start Trip")
                                        .fontWeight(.semibold)
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.orange)
                                .cornerRadius(12)
                            }
                            .accessibilityLabel("Enable Location to Start Trip")
                            .accessibilityHint("Double tap to enable location services")
                            .accessibilityAddTraits(.isButton)
                            .padding()
                            .background(Color(UIColor.secondarySystemBackground))
                            .cornerRadius(12)
                        }
                    } else if trip.status == .inProgress {
                        CompleteTripButton {
                            showingCompleteSheet = true
                        }
                    }
                }
                .padding()
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle("Trip Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") {
                        dismiss()
                    }
                    .accessibilityLabel("Close")
                    .accessibilityHint("Double tap to close trip details")
                }
            }
            .task {
                await vehicleViewModel.fetchVehicles()
            }
            .sheet(isPresented: $showingCompleteSheet) {
                CompleteTripSheet(
                    distance: $completionDistance,
                    notes: $completionNotes,
                    onComplete: {
                        Task {
                            guard let distanceValue = Decimal(string: completionDistance) else { return }
                            let success = await tripViewModel.completeTrip(
                                trip,
                                distanceKm: distanceValue,
                                notes: completionNotes.isEmpty ? nil : completionNotes
                            )
                            if success {
                                showingCompleteSheet = false
                                dismiss()
                            }
                        }
                    },
                    onCancel: {
                        showingCompleteSheet = false
                    }
                )
            }
            .alert("Trip Started", isPresented: $showingStartSuccess) {
                Button("OK") {
                    dismiss()
                }
            } message: {
                Text("Your trip has been started successfully. Drive safely!")
            }
            .alert("Error", isPresented: $tripViewModel.showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(tripViewModel.errorMessage ?? "An error occurred")
            }
            .sheet(isPresented: $showingLocationPermission) {
                LocationPermissionView()
            }
        }
    }
}

// MARK: - Route Map View
struct RouteMapView: View {
    let trip: Trip
    @State private var route: MKRoute?
    
    var body: some View {
        Map {
            if let start = trip.startCoordinate {
                Marker("Start", coordinate: start)
                    .tint(.green)
            }
            
            if let end = trip.endCoordinate {
                Marker("End", coordinate: end)
                    .tint(.red)
            }
            
            if let route = route {
                MapPolyline(route)
                    .stroke(.blue, lineWidth: 5)
            }
        }
        .task {
            await calculateRoute()
        }
        .onTapGesture {
            openInMaps()
        }
    }
    
    private func calculateRoute() async {
        guard let start = trip.startCoordinate, let end = trip.endCoordinate else { return }
        
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: start))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: end))
        request.transportType = .automobile
        
        let directions = MKDirections(request: request)
        do {
            let response = try await directions.calculate()
            withAnimation {
                route = response.routes.first
            }
        } catch {
            print("Failed to calculate route: \(error)")
        }
    }
    
    private func openInMaps() {
        guard let start = trip.startCoordinate, let end = trip.endCoordinate else { return }
        
        let startPlacemark = MKPlacemark(coordinate: start)
        let endPlacemark = MKPlacemark(coordinate: end)
        
        let startItem = MKMapItem(placemark: startPlacemark)
        startItem.name = trip.startLocation
        
        let endItem = MKMapItem(placemark: endPlacemark)
        endItem.name = trip.endLocation
        
        MKMapItem.openMaps(
            with: [startItem, endItem],
            launchOptions: [
                MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving
            ]
        )
    }
}

// MARK: - Trip Header Section
struct TripHeaderSection: View {
    let trip: Trip
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: statusIcon(for: trip.status))
                    .font(.system(size: 50))
                    .foregroundStyle(statusColor(for: trip.status))
                    .accessibilityHidden(true)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(trip.tripNumber)
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text(trip.status.displayName)
                        .font(.subheadline)
                        .foregroundColor(statusColor(for: trip.status))
                }
                
                Spacer()
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
    }
    
    private func statusIcon(for status: TripStatus) -> String {
        switch status {
        case .scheduled: return "calendar.badge.clock"
        case .inProgress: return "location.fill.viewfinder"
        case .completed: return "checkmark.circle.fill"
        case .cancelled: return "xmark.circle.fill"
        }
    }
    
    private func statusColor(for status: TripStatus) -> Color {
        switch status {
        case .scheduled: return .orange
        case .inProgress: return .blue
        case .completed: return .green
        case .cancelled: return .red
        }
    }
}

// MARK: - Route Section
struct RouteSection: View {
    let trip: Trip
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "map")
                    .foregroundStyle(.purple)
                    .accessibilityHidden(true)
                Text("Route Details")
                    .font(.headline)
                    .accessibilityHeading(.h2)
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 12) {
                RoutePoint(
                    icon: "location.circle.fill",
                    color: .green,
                    title: "Start Location",
                    location: trip.startLocation
                )
                
                Image(systemName: "arrow.down")
                    .foregroundStyle(.secondary)
                    .font(.title3)
                    .padding(.leading, 30)
                    .accessibilityHidden(true)
                
                RoutePoint(
                    icon: "mappin.circle.fill",
                    color: .red,
                    title: "End Location",
                    location: trip.endLocation
                )
            }
            .padding()
            .background(Color(UIColor.tertiarySystemBackground))
            .cornerRadius(10)
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
    }
}

struct RoutePoint: View {
    let icon: String
    let color: Color
    let title: String
    let location: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
                .frame(width: 30)
                .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(location)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(location)")
    }
}

// MARK: - Vehicle Detail Section
struct VehicleDetailSection: View {
    let vehicle: Vehicle
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "car.fill")
                    .foregroundStyle(.purple)
                    .accessibilityHidden(true)
                Text("Vehicle")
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
                
                Divider()
                
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    VehicleDetailItem(icon: "number.square", label: "License Plate", value: vehicle.licensePlate)
                    VehicleDetailItem(icon: "gauge", label: "Mileage", value: "\(vehicle.mileage) km")
                    
                    if let fuelType = vehicle.fuelType {
                        VehicleDetailItem(icon: "fuelpump", label: "Fuel Type", value: fuelType)
                    }
                    
                    if let capacity = vehicle.capacity {
                        VehicleDetailItem(icon: "person.2", label: "Capacity", value: "\(capacity) seats")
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
    }
}

struct VehicleDetailItem: View {
    let icon: String
    let label: String
    let value: String
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 20)
                .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.caption)
                    .fontWeight(.medium)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
    }
}

// MARK: - Time Section
struct TimeSection: View {
    let trip: Trip
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "clock")
                    .foregroundStyle(.purple)
                    .accessibilityHidden(true)
                Text("Schedule")
                    .font(.headline)
                    .accessibilityHeading(.h2)
                Spacer()
            }
            
            VStack(spacing: 12) {
                TimeItem(
                    icon: "calendar.badge.clock",
                    label: "Scheduled Start",
                    time: trip.scheduledStart
                )
                
                if let startTime = trip.startTime {
                    Divider()
                    TimeItem(
                        icon: "play.circle.fill",
                        label: "Actual Start",
                        time: startTime,
                        color: .blue
                    )
                }
                
                if let endTime = trip.endTime {
                    TimeItem(
                        icon: "checkmark.circle.fill",
                        label: "Actual End",
                        time: endTime,
                        color: .green
                    )
                }
            }
            .padding()
            .background(Color(UIColor.tertiarySystemBackground))
            .cornerRadius(10)
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
    }
}

struct TimeItem: View {
    let icon: String
    let label: String
    let time: Date
    var color: Color = .secondary
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 25)
                .accessibilityHidden(true)
            
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            Spacer()
            
            Text(formatDateTime(time))
                .font(.subheadline)
                .fontWeight(.medium)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(formatDateTime(time))")
    }
    
    private func formatDateTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Detail Section
struct DetailSection: View {
    let title: String
    let icon: String
    let content: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(.purple)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.headline)
                    .accessibilityHeading(.h2)
                Spacer()
            }
            
            Text(content)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(UIColor.tertiarySystemBackground))
                .cornerRadius(10)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(content)")
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
    }
}

// MARK: - Distance Section
struct DistanceSection: View {
    let distance: Decimal
    let duration: TimeInterval?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "chart.bar")
                    .foregroundStyle(.purple)
                    .accessibilityHidden(true)
                Text("Trip Summary")
                    .font(.headline)
                    .accessibilityHeading(.h2)
                Spacer()
            }
            
            HStack(spacing: 20) {
                SummaryItem(
                    icon: "location.fill",
                    label: "Distance",
                    value: "\(distance) km",
                    color: .blue
                )
                
                if let duration = duration {
                    SummaryItem(
                        icon: "clock.fill",
                        label: "Duration",
                        value: formatDuration(duration),
                        color: .green
                    )
                }
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }
}

struct SummaryItem: View {
    let icon: String
    let label: String
    let value: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)
                .accessibilityHidden(true)
                
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.title3)
                    .fontWeight(.semibold)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(UIColor.tertiarySystemBackground))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
    }
}

// MARK: - Action Buttons
struct StartTripButton: View {
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: "play.fill")
                    .accessibilityHidden(true)
                Text("Start Trip")
                    .fontWeight(.semibold)
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.green)
            .cornerRadius(12)
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
        .accessibilityLabel("Start Trip")
        .accessibilityHint("Double tap to start this trip")
        .accessibilityAddTraits(.isButton)
    }
}

struct CompleteTripButton: View {
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .accessibilityHidden(true)
                Text("Complete Trip")
                    .fontWeight(.semibold)
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.blue)
            .cornerRadius(12)
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
        .accessibilityLabel("Complete Trip")
        .accessibilityHint("Double tap to complete this trip")
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Geofencing Status Section
struct GeofencingStatusSection: View {
    let isTracking: Bool
    let isWithinGeofence: Bool
    let lastViolationTime: Date?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "location.fill.viewfinder")
                    .foregroundStyle(.purple)
                    .accessibilityHidden(true)
                Text("Live Tracking")
                    .font(.headline)
                    .accessibilityHeading(.h2)
                Spacer()
                
                if isTracking {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 8, height: 8)
                            .accessibilityHidden(true)
                        Text("Active")
                            .font(.caption)
                            .foregroundStyle(.green)
                    }
                    .accessibilityLabel("Tracking active")
                }
            }
            
            VStack(spacing: 12) {
                // Tracking Status
                HStack(spacing: 12) {
                    Image(systemName: isTracking ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(isTracking ? .green : .orange)
                        .frame(width: 25)
                        .accessibilityHidden(true)
                    
                    Text(isTracking ? "Location tracking active" : "Location tracking inactive")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    
                    Spacer()
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(isTracking ? "Location tracking active" : "Location tracking inactive")
                
                    // Geofence Status
                if isTracking {
                    Divider()
                        .accessibilityHidden(true)
                    
                    HStack(spacing: 12) {
                        Image(systemName: isWithinGeofence ? "checkmark.shield.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(isWithinGeofence ? .green : .red)
                            .frame(width: 25)
                            .accessibilityHidden(true)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(isWithinGeofence ? "On Route" : "Off Route")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundStyle(isWithinGeofence ? .green : .red)
                            
                            if !isWithinGeofence {
                                Text("You have left the designated route")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        
                        Spacer()
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(isWithinGeofence ? "On Route" : "Off Route. You have left the designated route")
                    
                    // Last Violation
                    if let violationTime = lastViolationTime {
                        Divider()
                            .accessibilityHidden(true)
                        
                        HStack(spacing: 12) {
                            Image(systemName: "clock.fill")
                                .foregroundStyle(.orange)
                                .frame(width: 25)
                                .accessibilityHidden(true)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Last violation")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(formatTime(violationTime))
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                            }
                            
                            Spacer()
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("Last violation: \(formatTime(violationTime))")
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
    }
    
    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Complete Trip Sheet

struct CompleteTripSheet: View {
    @Binding var distance: String
    @Binding var notes: String
    let onComplete: () -> Void
    let onCancel: () -> Void
    
    var body: some View {
        NavigationView {
            Form {
                Section("Trip Completion") {
                    TextField("Actual Distance (km) *", text: $distance)
                        .keyboardType(.decimalPad)
                        .accessibilityLabel("Actual Distance")
                        .accessibilityHint("Required field. Enter the actual distance traveled in kilometers")
                }
                
                Section("Additional Notes") {
                    TextEditor(text: $notes)
                        .frame(minHeight: 100)
                        .accessibilityLabel("Additional Notes")
                        .accessibilityHint("Optional. Enter any additional notes about the trip")
                }
                
                Section {
                    Button(action: onComplete) {
                        HStack {
                            Spacer()
                            Text("Complete Trip")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .disabled(distance.isEmpty || Decimal(string: distance) == nil)
                }
            }
            .navigationTitle("Complete Trip")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel", action: onCancel)
                        .accessibilityLabel("Cancel")
                        .accessibilityHint("Double tap to cancel completing trip")
                }
            }
        }
    }
}

#Preview {
    TripDetailView(trip: Trip(
        id: UUID(),
        vehicleId: UUID(),
        driverId: UUID(),
        tripNumber: "TRIP-20260113-001",
        status: .scheduled,
        startLocation: "Downtown Office",
        endLocation: "Airport Terminal",
        startTime: nil,
        endTime: nil,
        scheduledStart: Date(),
        startLat: 37.7749,
        startLng: -122.4194,
        endLat: 37.6213,
        endLng: -122.3790,
        distanceKm: nil,
        purpose: "Airport pickup",
        notes: "Client meeting",
        createdAt: Date(),
        updatedAt: Date()
    ))
}
