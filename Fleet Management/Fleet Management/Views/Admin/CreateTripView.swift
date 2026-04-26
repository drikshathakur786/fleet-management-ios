//
//  CreateTripView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 13/01/26.
//

import SwiftUI

struct CreateTripView: View {
    @StateObject private var tripViewModel = TripViewModel.shared
    @StateObject private var vehicleViewModel = VehicleViewModel.shared
    @StateObject private var userViewModel = AdminViewModel.shared
    @Environment(\.dismiss) var dismiss
    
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
        // Get drivers who are not currently on duty (no active trips)
        let activeDriverIds = Set(tripViewModel.trips.filter { $0.status == .inProgress }.map { $0.driverId })
        return userViewModel.users.filter { user in
            user.role == "driver" && !activeDriverIds.contains(user.id)
        }
    }
    
    var body: some View {
        NavigationView {
            Form {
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
                        .accessibilityLabel("Select Driver")
                        .accessibilityHint("Required field. Choose a driver for this trip")
                        .onChange(of: tripViewModel.selectedDriverId) { oldValue, newValue in
                            // Reset vehicle selection when driver changes
                            tripViewModel.selectedVehicleId = nil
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
                        .accessibilityLabel("Select Vehicle")
                        .accessibilityHint("Required field. Choose a vehicle for this trip")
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
                                .accessibilityHidden(true)
                        }
                    }
                    .accessibilityLabel("Start Location")
                    .accessibilityValue(tripViewModel.startLocation.isEmpty ? "Not selected" : tripViewModel.startLocation)
                    .accessibilityHint("Required field. Double tap to select start location on map")
                    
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
                                .accessibilityHidden(true)
                        }
                    }
                    .accessibilityLabel("End Location")
                    .accessibilityValue(tripViewModel.endLocation.isEmpty ? "Not selected" : tripViewModel.endLocation)
                    .accessibilityHint("Required field. Double tap to select end location on map")
                    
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
                        .accessibilityLabel("Start Date and Time")
                        .accessibilityHint("Required field. Select the scheduled start date and time for the trip")
                }
                
                Section("Additional Information") {
                    TextField("Purpose", text: $tripViewModel.purpose)
                        .textInputAutocapitalization(.sentences)
                        .accessibilityLabel("Purpose")
                        .accessibilityHint("Optional. Enter the purpose of this trip")
                }
                
                Section("Notes") {
                    TextEditor(text: $tripViewModel.notes)
                        .frame(minHeight: 80)
                }
                
                Section {
                    Button {
                        Task {
                            let success = await tripViewModel.createTrip()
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
                                Text("Create Trip")
                                    .fontWeight(.semibold)
                            }
                            Spacer()
                        }
                    }
                    .disabled(tripViewModel.isLoading || !isFormValid)
                }
            }
            .navigationTitle("Create Trip")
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
    CreateTripView()
}
