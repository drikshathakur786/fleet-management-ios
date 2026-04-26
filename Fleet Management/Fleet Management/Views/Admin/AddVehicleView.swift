//
//  AddVehicleView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 08/01/26.
//

import SwiftUI

struct AddVehicleView: View {
    @StateObject private var viewModel = VehicleViewModel.shared
    @Environment(\.dismiss) var dismiss
    
    @State private var selectedYear: Int = Calendar.current.component(.year, from: Date())
    @State private var selectedFuelType: String = ""
    
    // Track if fields have been edited for validation feedback
    @State private var hasEditedVehicleNumber = false
    @State private var hasEditedMake = false
    @State private var hasEditedModel = false
    @State private var hasEditedVin = false
    
    private let fuelTypes = ["Petrol", "Diesel", "Electric", "Hybrid", "CNG", "LPG"]
    
    private var currentYear: Int {
        Calendar.current.component(.year, from: Date())
    }
    
    private var yearRange: [Int] {
        Array(1900...currentYear).reversed()
    }
    
    // Individual field validation
    private var isVehicleNumberValid: Bool {
        let trimmed = viewModel.vehicleNumber.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && VehicleViewModel.isValidIndianVehicleNumber(trimmed)
    }
    
    private var isMakeValid: Bool {
        !viewModel.make.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private var isModelValid: Bool {
        !viewModel.model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private var isVinValid: Bool {
        !viewModel.vin.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private var isFormValid: Bool {
        isVehicleNumberValid &&
        isMakeValid &&
        isModelValid &&
        isVinValid &&
        selectedYear >= 1900 && selectedYear <= currentYear
    }
    
    // Show validation error for field
    private func showValidationError(for field: String) -> Bool {
        switch field {
        case "vehicleNumber":
            return hasEditedVehicleNumber && !isVehicleNumberValid
        case "make":
            return hasEditedMake && !isMakeValid
        case "model":
            return hasEditedModel && !isModelValid
        case "vin":
            return hasEditedVin && !isVinValid
        default:
            return false
        }
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section("Basic Information") {
                    TextField("Vehicle Number", text: $viewModel.vehicleNumber)
                        .font(.body)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .onChange(of: viewModel.vehicleNumber) { _, _ in
                            hasEditedVehicleNumber = true
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(showValidationError(for: "vehicleNumber") ? Color.red : Color.clear, lineWidth: 1)
                                .padding(.horizontal, -4)
                        )
                        .accessibilityLabel("Vehicle Number")
                        .accessibilityHint(showValidationError(for: "vehicleNumber") ? "Invalid format. Enter Indian vehicle number (e.g., MH12AB1234)" : "Required field. Enter the vehicle number")
                    
                    if showValidationError(for: "vehicleNumber") {
                        Text("Invalid format. Use format like MH12AB1234 or 22BH3456AB")
                            .font(.caption)
                            .foregroundColor(.red)
                            .padding(.horizontal, 4)
                            .accessibilityLabel("Validation error: Invalid format. Use format like MH12AB1234 or 22BH3456AB")
                    }
                    
                    TextField("Make", text: $viewModel.make)
                        .font(.body)
                        .textInputAutocapitalization(.words)
                        .onChange(of: viewModel.make) { _, _ in
                            hasEditedMake = true
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(showValidationError(for: "make") ? Color.red : Color.clear, lineWidth: 1)
                                .padding(.horizontal, -4)
                        )
                        .accessibilityLabel("Make")
                        .accessibilityHint(showValidationError(for: "make") ? "Make is required" : "Required field. Enter the vehicle manufacturer")
                    
                    TextField("Model", text: $viewModel.model)
                        .font(.body)
                        .textInputAutocapitalization(.words)
                        .onChange(of: viewModel.model) { _, _ in
                            hasEditedModel = true
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(showValidationError(for: "model") ? Color.red : Color.clear, lineWidth: 1)
                                .padding(.horizontal, -4)
                        )
                        .accessibilityLabel("Model")
                        .accessibilityHint(showValidationError(for: "model") ? "Model is required" : "Required field. Enter the vehicle model")
                    
                    Picker("Year", selection: $selectedYear) {
                        ForEach(yearRange, id: \.self) { year in
                            Text(formatYear(year)).tag(year)
                        }
                    }
                    .accessibilityLabel("Year")
                    .accessibilityHint("Required field. Select the vehicle year")
                }
                
                Section("Vehicle Details") {
                    TextField("VIN", text: $viewModel.vin)
                        .font(.body)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .onChange(of: viewModel.vin) { _, _ in
                            hasEditedVin = true
                        }
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(showValidationError(for: "vin") ? Color.red : Color.clear, lineWidth: 1)
                                .padding(.horizontal, -4)
                        )
                        .accessibilityLabel("VIN")
                        .accessibilityHint(showValidationError(for: "vin") ? "VIN is required" : "Required field. Enter the vehicle identification number")
                    
                    TextField("Color", text: $viewModel.color)
                        .font(.body)
                        .textInputAutocapitalization(.words)
                        .accessibilityLabel("Color")
                        .accessibilityHint("Optional. Enter the vehicle color")
                    
                    TextField("Mileage (km)", text: $viewModel.mileage)
                        .font(.body)
                        .keyboardType(.numberPad)
                        .accessibilityLabel("Mileage")
                        .accessibilityHint("Optional. Enter the current vehicle mileage")
                }
                
                Section("Specifications") {
                    Picker("Fuel Type", selection: $selectedFuelType) {
                        Text("Select Fuel Type").tag("")
                        ForEach(fuelTypes, id: \.self) { fuelType in
                            Text(fuelType).tag(fuelType)
                        }
                    }
                    .accessibilityLabel("Fuel Type")
                    .accessibilityHint("Optional. Select the fuel type")
                }
                
                Section("Additional Notes") {
                    TextEditor(text: $viewModel.notes)
                        .font(.body)
                        .frame(minHeight: 100)
                        .accessibilityLabel("Additional Notes")
                        .accessibilityHint("Optional. Enter any additional notes about the vehicle")
                }
                
                Section {
                    Button {
                        // Mark all fields as edited to show validation errors
                        hasEditedVehicleNumber = true
                        hasEditedMake = true
                        hasEditedModel = true
                        hasEditedVin = true
                        
                        // Only proceed if form is valid
                        guard isFormValid else { return }
                        
                        Task {
                            viewModel.year = String(selectedYear)
                            viewModel.fuelType = selectedFuelType
                            let success = await viewModel.addVehicle()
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
                                Text("Add Vehicle")
                                    .font(.body)
                                    .fontWeight(.semibold)
                            }
                            Spacer()
                        }
                    }
                    .disabled(viewModel.isLoading || !isFormValid)
                    .accessibilityLabel(viewModel.isLoading ? "Adding vehicle, please wait" : "Add Vehicle")
                    .accessibilityHint(isFormValid ? "Double tap to add the vehicle to the fleet" : "Complete all required fields to enable this button")
                }
            }
            .navigationTitle("Add Vehicle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "An error occurred")
            }
        }
    }
    
    // Format year without commas
    private func formatYear(_ year: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .none
        formatter.groupingSeparator = ""
        return formatter.string(from: NSNumber(value: year)) ?? "\(year)"
    }
}

#Preview {
    AddVehicleView()
}
