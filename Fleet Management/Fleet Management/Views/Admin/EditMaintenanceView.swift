//
//  EditMaintenanceView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 13/01/26.
//

import SwiftUI

struct EditMaintenanceView: View {
    @StateObject private var viewModel = MaintenanceViewModel.shared
    @Environment(\.dismiss) var dismiss
    let record: MaintenanceRecord
    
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
                    }
                }
                
                Section("Maintenance Personal") {
                    Picker("Assign Maintenance Personal", selection: $viewModel.selectedMaintainerId) {
                        Text("Unassigned").tag(nil as String?)
                        ForEach(viewModel.maintainers) { maintainer in
                            Text(maintainer.fullName ?? maintainer.email).tag(maintainer.id as String?)
                        }
                    }
                }
                
                Section("Maintenance Details") {
                    Picker("Type", selection: $viewModel.maintenanceType) {
                        ForEach(MaintenanceType.allCases, id: \.self) { type in
                            Text(type.displayName).tag(type)
                        }
                    }
                    
                    TextField("Title *", text: $viewModel.title)
                        .textInputAutocapitalization(.words)
                    
                    DatePicker("Scheduled Date", selection: $viewModel.scheduledDate, displayedComponents: [.date, .hourAndMinute])
                }
                
                Section("Description") {
                    TextEditor(text: $viewModel.description)
                        .frame(minHeight: 80)
                }
                
                Section("Cost") {
                    TextField("Estimated Cost", text: $viewModel.cost)
                        .keyboardType(.decimalPad)
                }
                
                Section("Additional Notes") {
                    TextEditor(text: $viewModel.notes)
                        .frame(minHeight: 80)
                }
                
                Section {
                    Button {
                        Task {
                            let success = await viewModel.updateMaintenance(record)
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
                                Text("Update Maintenance")
                                    .fontWeight(.semibold)
                            }
                            Spacer()
                        }
                    }
                    .disabled(viewModel.isLoading || viewModel.vehicles.isEmpty)
                }
                
                Section {
                    Button(role: .destructive) {
                        Task {
                            await viewModel.deleteMaintenance(record)
                            dismiss()
                        }
                    } label: {
                        HStack {
                            Spacer()
                            if viewModel.isLoading {
                                ProgressView()
                            } else {
                                Text("Delete Maintenance")
                                    .fontWeight(.semibold)
                            }
                            Spacer()
                        }
                    }
                    .disabled(viewModel.isLoading)
                }
            }
            .navigationTitle("Edit Maintenance")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .task {
                await viewModel.fetchVehicles()
                await viewModel.fetchMaintainers()
                viewModel.loadMaintenanceData(record)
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
    EditMaintenanceView(record: MaintenanceRecord(
        id: UUID(),
        vehicleId: UUID(),
        maintainerId: nil,
        maintenanceType: .routine,
        status: .scheduled,
        title: "Oil Change",
        description: "Regular oil change",
        scheduledDate: Date(),
        completedDate: nil,
        cost: 50.00,
        mileageAtMaintenance: nil,
        nextMaintenanceDate: nil,
        notes: "Test maintenance",
        createdAt: Date(),
        updatedAt: Date()
    ))
}
