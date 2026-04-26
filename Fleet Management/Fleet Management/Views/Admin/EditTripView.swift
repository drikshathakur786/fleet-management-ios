//
//  EditTripView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 13/01/26.
//

import SwiftUI

struct EditTripView: View {
    @StateObject private var tripViewModel = TripViewModel.shared
    @StateObject private var vehicleViewModel = VehicleViewModel.shared
    @StateObject private var userViewModel = AdminViewModel.shared
    @Environment(\.dismiss) var dismiss
    let trip: Trip
    
    @State private var showStartPicker = false
    @State private var showEndPicker = false
    
    private var availableVehicles: [Vehicle] {
        // Only show vehicles that are assigned to the selected driver
        guard let selectedDriver = tripViewModel.selectedDriverId else {
            return []
        }
        return vehicleViewModel.vehicles.filter { vehicle in
            vehicle.assignedDriverId == selectedDriver
        }
    }
    
    private var drivers: [UserInfo] {
        // Get drivers who are not currently on duty (no active trips), or the current trip's driver
        let activeDriverIds = Set(tripViewModel.trips.filter { $0.status == .inProgress }.map { $0.driverId })
        return userViewModel.users.filter { user in
            user.role == "driver" && (!activeDriverIds.contains(user.id) || user.id == trip.driverId)
        }
    }
    
    private var canEdit: Bool {
        trip.status == .scheduled
    }
    
    var body: some View {
        NavigationView {
            Form {
                if !canEdit {
                    Section {
                        HStack {
                            Image(systemName: "info.circle.fill")
                                .foregroundStyle(.orange)
                            Text("This trip cannot be edited because it's already \(trip.status.displayName.lowercased())")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                
                Section("Driver & Vehicle") {
                    if drivers.isEmpty {
                        HStack {
                            ProgressView()
                            Text("Loading drivers...")
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        Picker("Select Driver *", selection: $tripViewModel.selectedDriverId) {
                            Text("Choose a driver").tag(nil as UUID?)
                            ForEach(drivers) { driver in
                                Text(driver.email ?? "No Email")
                                    .tag(driver.id as UUID?)
                            }
                        }
                        .disabled(!canEdit)
                        .onChange(of: tripViewModel.selectedDriverId) { oldValue, newValue in
                            // Reset vehicle selection when driver changes
                            if canEdit {
                                tripViewModel.selectedVehicleId = nil
                            }
                        }
                    }
                    
                    if tripViewModel.selectedDriverId == nil {
                        Text("Please select a driver first")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else if availableVehicles.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("No vehicle assigned to this driver")
                                .font(.caption)
                                .foregroundStyle(.orange)
                            Text("Please assign a vehicle to this driver in the Vehicle Management section first.")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        Picker("Select Vehicle *", selection: $tripViewModel.selectedVehicleId) {
                            Text("Choose a vehicle").tag(nil as UUID?)
                            ForEach(availableVehicles) { vehicle in
                                HStack {
                                    Text("\(vehicle.vehicleNumber) - \(vehicle.make) \(vehicle.model)")
                                    if vehicle.status != .available {
                                        Text("(\(vehicle.status.displayName))").font(.caption).foregroundColor(.secondary)
                                    }
                                }
                                .tag(vehicle.id as UUID?)
                            }
                        }
                        .disabled(!canEdit)
                    }
                }
                
                Section("Route Details") {
                    Button(action: { showStartPicker = true }) {
                        HStack {
                            Text("Start Location *")
                                .foregroundColor(.primary)
                            Spacer()
                            if tripViewModel.startLocation.isEmpty {
                                Text("Select on Map")
                                    .foregroundColor(.secondary)
                            } else {
                                Text(tripViewModel.startLocation)
                                    .foregroundColor(.primary)
                                    .lineLimit(1)
                            }
                            Image(systemName: "map")
                        }
                    }
                    .disabled(!canEdit)
                    
                    Button(action: { showEndPicker = true }) {
                        HStack {
                            Text("End Location *")
                                .foregroundColor(.primary)
                            Spacer()
                            if tripViewModel.endLocation.isEmpty {
                                Text("Select on Map")
                                    .foregroundColor(.secondary)
                            } else {
                                Text(tripViewModel.endLocation)
                                    .foregroundColor(.primary)
                                    .lineLimit(1)
                            }
                            Image(systemName: "map")
                        }
                    }
                    .disabled(!canEdit)
                    
                    HStack {
                        Text("Estimated Distance")
                        Spacer()
                        if tripViewModel.estimatedDistance.isEmpty {
                            Text("Auto-calculated")
                                .foregroundColor(.secondary)
                        } else {
                            Text("\(tripViewModel.estimatedDistance) km")
                                .foregroundColor(.primary)
                        }
                    }
                }
                
                Section("Schedule") {
                    DatePicker("Start Date & Time *", selection: $tripViewModel.scheduledStart, displayedComponents: [.date, .hourAndMinute])
                        .disabled(!canEdit)
                }
                
                Section("Additional Information") {
                    TextField("Purpose", text: $tripViewModel.purpose)
                        .textInputAutocapitalization(.sentences)
                        .disabled(!canEdit)
                }
                
                Section("Notes") {
                    TextEditor(text: $tripViewModel.notes)
                        .frame(minHeight: 80)
                        .disabled(!canEdit)
                }
                
                if canEdit {
                    Section {
                        Button {
                            Task {
                                let success = await tripViewModel.updateTrip(trip)
                                if success {
                                    dismiss()
                                }
                            }
                        } label: {
                            HStack {
                                Spacer()
                                if tripViewModel.isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle())
                                } else {
                                    Text("Update Trip")
                                        .fontWeight(.semibold)
                                }
                                Spacer()
                            }
                        }
                        .disabled(tripViewModel.isLoading || !isFormValid)
                    }
                }
                
                if canEdit {
                    Section {
                        Button(role: .destructive) {
                            Task {
                                _ = await tripViewModel.deleteTrip(trip)
                                dismiss()
                            }
                        } label: {
                            HStack {
                                Spacer()
                                if tripViewModel.isLoading {
                                    ProgressView()
                                } else {
                                    Text("Delete Trip")
                                        .fontWeight(.semibold)
                                }
                                Spacer()
                            }
                        }
                        .disabled(tripViewModel.isLoading)
                    }
                }
            }
            .navigationTitle("Edit Trip")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showStartPicker) {
                LocationPickerView(
                    selectedCoordinate: $tripViewModel.startCoordinate,
                    addressString: $tripViewModel.startLocation
                )
            }
            .sheet(isPresented: $showEndPicker) {
                LocationPickerView(
                    selectedCoordinate: $tripViewModel.endCoordinate,
                    addressString: $tripViewModel.endLocation
                )
            }
            .task {
                await loadData()
                tripViewModel.loadTripData(trip)
            }
            .alert("Error", isPresented: $tripViewModel.showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(tripViewModel.errorMessage ?? "An error occurred")
            }
        }
    }
    
    private var isFormValid: Bool {
        tripViewModel.selectedDriverId != nil &&
        tripViewModel.selectedVehicleId != nil &&
        !tripViewModel.startLocation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !tripViewModel.endLocation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private func loadData() async {
        await vehicleViewModel.fetchVehicles()
        await userViewModel.fetchUsers()
        await tripViewModel.fetchAllTrips()
    }
}

#Preview {
    EditTripView(trip: Trip(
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
