//
//  ScheduleMaintenanceView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 08/01/26.
//

import SwiftUI

struct ScheduleMaintenanceView: View {
    @StateObject private var viewModel = MaintenanceViewModel.shared
    @Environment(\.dismiss) var dismiss
    
    private var isFormValid: Bool {
        viewModel.selectedVehicleId != nil &&
        !viewModel.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section("Vehicle Selection") {
                    if viewModel.vehicles.isEmpty {
                        HStack {
                            ProgressView()
                            Text("Loading vehicles...")
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        Picker("Select Vehicle *", selection: $viewModel.selectedVehicleId) {
                            Text("Choose a vehicle").tag(nil as UUID?)
                            ForEach(viewModel.vehicles) { vehicle in
                                Text("\(vehicle.vehicleNumber) - \(vehicle.make) \(vehicle.model)")
                                    .tag(vehicle.id as UUID?)
                            }
                        }
                        .accessibilityLabel("Select Vehicle")
                        .accessibilityHint("Required field. Choose a vehicle for maintenance")
                    }
                    
                    if AuthViewModel.shared.userRole == .admin {
                        Picker("Assign Maintenance Personal", selection: $viewModel.selectedMaintainerId) {
                            Text("Unassigned").tag(nil as String?)
                            ForEach(viewModel.maintainers) { maintainer in
                                Text(maintainer.fullName ?? maintainer.email)
                                    .tag(maintainer.id as String?)
                            }
                        }
                        .accessibilityLabel("Assign Maintenance Personal")
                        .accessibilityHint("Optional. Select a maintenance personal to assign")
                    } else if AuthViewModel.shared.userRole == .maintainer {
                        HStack {
                            Text("Assigned Maintainer")
                            Spacer()
                            Text("You (Self)")
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    if viewModel.maintainers.isEmpty && !viewModel.isLoading && AuthViewModel.shared.userRole == .admin {
                        Text("No maintainers found")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                
                Section("Maintenance Details") {
                    Picker("Type", selection: $viewModel.maintenanceType) {
                        ForEach(MaintenanceType.allCases, id: \.self) { type in
                            Text(type.displayName).tag(type)
                        }
                    }
                    .accessibilityLabel("Maintenance Type")
                    .accessibilityHint("Select the type of maintenance")
                    
                    TextField("Title", text: $viewModel.title)
                        .textInputAutocapitalization(.words)
                        .accessibilityLabel("Title")
                        .accessibilityHint("Required field. Enter a title for the maintenance")
                    
                    DatePicker("Scheduled Date", selection: $viewModel.scheduledDate, displayedComponents: [.date, .hourAndMinute])
                        .accessibilityLabel("Scheduled Date")
                        .accessibilityHint("Select the scheduled date and time for maintenance")
                }
                
                Section("Description") {
                    TextEditor(text: $viewModel.description)
                        .frame(minHeight: 80)
                        .accessibilityLabel("Description")
                        .accessibilityHint("Optional. Enter a description of the maintenance")
                }
                
                Section("Cost") {
                    TextField("Estimated Cost", text: $viewModel.cost)
                        .keyboardType(.decimalPad)
                        .accessibilityLabel("Estimated Cost")
                        .accessibilityHint("Optional. Enter the estimated cost for maintenance")
                }
                
                Section("Additional Notes") {
                    TextEditor(text: $viewModel.notes)
                        .frame(minHeight: 80)
                        .accessibilityLabel("Additional Notes")
                        .accessibilityHint("Optional. Enter any additional notes")
                }
                
                Section {
                    Button {
                        Task {
                            let success = await viewModel.scheduleMaintenance()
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
                                Text("Schedule Maintenance")
                                    .fontWeight(.semibold)
                            }
                            Spacer()
                        }
                    }
                    .disabled(viewModel.isLoading || viewModel.vehicles.isEmpty || !isFormValid)
                    .accessibilityLabel(viewModel.isLoading ? "Scheduling maintenance, please wait" : "Schedule Maintenance")
                    .accessibilityHint(isFormValid ? "Double tap to schedule maintenance" : "Select a vehicle and enter a title to enable this button")
                }
            }
            .navigationTitle("Schedule Maintenance")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .accessibilityLabel("Cancel")
                    .accessibilityHint("Double tap to cancel scheduling maintenance")
                }
            }
            .task {
                await viewModel.fetchVehicles()
                await viewModel.fetchMaintainers()
            }
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? "An error occurred")
            }
        }
    }
}

#Preview {
    ScheduleMaintenanceView()
}
