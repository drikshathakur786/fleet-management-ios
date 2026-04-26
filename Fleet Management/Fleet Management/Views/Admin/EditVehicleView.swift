//
//  EditVehicleView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 13/01/26.
//

import SwiftUI

struct EditVehicleView: View {
    @StateObject private var viewModel = VehicleViewModel.shared
    @StateObject private var adminViewModel = AdminViewModel.shared
    @Environment(\.dismiss) var dismiss
    let vehicle: Vehicle
    
    @State private var selectedDriverId: UUID?
    @State private var drivers: [UserInfo] = []
    @State private var assignedDriverIds: Set<UUID> = []
    @State private var selectedYear: Int = Calendar.current.component(.year, from: Date())
    @State private var selectedFuelType: String = ""
    
    private let fuelTypes = ["Gasoline", "Diesel", "Electric", "Hybrid", "CNG", "LPG"]
    
    private var currentYear: Int {
        Calendar.current.component(.year, from: Date())
    }
    
    private var yearRange: [Int] {
        Array(1900...currentYear).reversed()
    }
    
    private var isFormValid: Bool {
        let trimmedVehicleNumber = viewModel.vehicleNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmedVehicleNumber.isEmpty &&
        VehicleViewModel.isValidIndianVehicleNumber(trimmedVehicleNumber) &&
        !viewModel.make.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !viewModel.model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !viewModel.vin.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        selectedYear >= 1900 && selectedYear <= currentYear
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section("Vehicle Information") {
                    TextField("Vehicle Number", text: $viewModel.vehicleNumber)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .accessibilityLabel("Vehicle Number")
                        .accessibilityHint("Required field. Enter the vehicle number")
                    
                    TextField("Make", text: $viewModel.make)
                        .textInputAutocapitalization(.words)
                        .accessibilityLabel("Make")
                        .accessibilityHint("Required field. Enter the vehicle manufacturer")
                    
                    TextField("Model", text: $viewModel.model)
                        .textInputAutocapitalization(.words)
                        .accessibilityLabel("Model")
                        .accessibilityHint("Required field. Enter the vehicle model")
                    
                    Picker("Year", selection: $selectedYear) {
                        ForEach(yearRange, id: \.self) { year in
                            Text("\(year)").tag(year)
                        }
                    }
                    .accessibilityLabel("Year")
                    .accessibilityHint("Required field. Select the vehicle year")
                    
                    TextField("Color", text: $viewModel.color)
                        .textInputAutocapitalization(.words)
                        .accessibilityLabel("Color")
                        .accessibilityHint("Optional. Enter the vehicle color")
                }
                
                Section("Identification") {
                    TextField("VIN", text: $viewModel.vin)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .accessibilityLabel("VIN")
                        .accessibilityHint("Required field. Enter the vehicle identification number")
                }
                
                Section("Vehicle Details") {
                    TextField("Mileage (km)", text: $viewModel.mileage)
                        .keyboardType(.numberPad)
                        .accessibilityLabel("Mileage")
                        .accessibilityHint("Optional. Enter the current vehicle mileage")
                    
                    Picker("Fuel Type", selection: $selectedFuelType) {
                        Text("Select Fuel Type").tag("")
                        ForEach(fuelTypes, id: \.self) { fuelType in
                            Text(fuelType).tag(fuelType)
                        }
                    }
                    .accessibilityLabel("Fuel Type")
                    .accessibilityHint("Optional. Select the fuel type")
                }
                
                Section("Notes") {
                    TextEditor(text: $viewModel.notes)
                        .frame(minHeight: 80)
                }
                
                Section("Driver Assignment") {
                    Picker("Assigned Driver", selection: $selectedDriverId) {
                        Text("No Driver Assigned").tag(nil as UUID?)
                        ForEach(drivers) { driver in
                            // Show driver if they're available OR if they're the currently assigned driver
                            if !assignedDriverIds.contains(driver.id) || driver.id == vehicle.assignedDriverId {
                                HStack {
                                    Text(driver.email ?? "Unknown")
                                    if assignedDriverIds.contains(driver.id) && driver.id == vehicle.assignedDriverId {
                                        Text("(Current)").font(.caption).foregroundColor(.secondary)
                                    }
                                }
                                .tag(driver.id as UUID?)
                            }
                        }
                    }
                    
                    // Show info about filtered drivers
                    let unavailableCount = drivers.filter { assignedDriverIds.contains($0.id) && $0.id != vehicle.assignedDriverId }.count
                    if unavailableCount > 0 {
                        Text("\(unavailableCount) driver(s) already assigned to other vehicles")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    
                    if selectedDriverId != vehicle.assignedDriverId {
                        Button {
                            Task {
                                await updateDriverAssignment()
                            }
                        } label: {
                            Text(selectedDriverId == nil ? "Unassign Driver" : "Assign Driver")
                                .foregroundStyle(.blue)
                        }
                    }
                }
                
                Section {
                    Button {
                        Task {
                            viewModel.year = String(selectedYear)
                            viewModel.fuelType = selectedFuelType
                            let success = await viewModel.updateVehicle(vehicle)
                            if success {
                                dismiss()
                            }
                        }
                    } label: {
                        HStack {
                            Spacer()
                            if viewModel.isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle())
                            } else {
                                Text("Update Vehicle")
                                    .fontWeight(.semibold)
                            }
                            Spacer()
                        }
                    }
                    .disabled(viewModel.isLoading || !isFormValid)
                    .accessibilityLabel(viewModel.isLoading ? "Updating vehicle, please wait" : "Update Vehicle")
                    .accessibilityHint(isFormValid ? "Double tap to update the vehicle" : "Complete all required fields to enable this button")
                }
                
                Section {
                    Button(role: .destructive) {
                        Task {
                            await viewModel.deleteVehicle(vehicle)
                            dismiss()
                        }
                    } label: {
                        HStack {
                            Spacer()
                            if viewModel.isLoading {
                                ProgressView()
                            } else {
                                Text("Delete Vehicle")
                                    .fontWeight(.semibold)
                            }
                            Spacer()
                        }
                    }
                    .disabled(viewModel.isLoading)
                }
            }
            .navigationTitle("Edit Vehicle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                viewModel.loadVehicleData(vehicle)
                selectedDriverId = vehicle.assignedDriverId
                selectedYear = vehicle.year
                selectedFuelType = vehicle.fuelType ?? ""
                Task {
                    await loadDrivers()
                }
            }
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "An error occurred")
            }
        }
    }
    
    private func loadDrivers() async {
        await adminViewModel.fetchUsers()
        drivers = adminViewModel.users.filter { $0.role == "driver" }
        assignedDriverIds = await viewModel.getAssignedDriverIds()
    }
    
    private func updateDriverAssignment() async {
        if let driverId = selectedDriverId {
            let success = await viewModel.assignDriverToVehicle(vehicleId: vehicle.id, driverId: driverId)
            if success {
                await viewModel.fetchVehicles()
            }
        } else {
            let success = await viewModel.unassignDriverFromVehicle(vehicleId: vehicle.id)
            if success {
                await viewModel.fetchVehicles()
            }
        }
    }
}

#Preview {
    EditVehicleView(vehicle: Vehicle(
        id: UUID(),
        vehicleNumber: "FL-001",
        make: "Toyota",
        model: "Camry",
        year: 2023,
        color: "Silver",
        vin: "1234567890",
        licensePlate: "ABC123",
        status: .available,
        mileage: 15000,
        fuelType: "Gasoline",
        capacity: 5,
        notes: "Test vehicle",
        assignedDriverId: nil,
        createdAt: Date(),
        updatedAt: Date()
    ))
}
