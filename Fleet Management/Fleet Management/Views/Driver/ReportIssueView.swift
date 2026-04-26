//
//  ReportIssueView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 13/01/26.
//

import SwiftUI

struct ReportIssueView: View {
    @StateObject private var maintenanceViewModel = MaintenanceViewModel.shared
    @StateObject private var vehicleViewModel = VehicleViewModel.shared
    @StateObject private var tripViewModel = TripViewModel.shared
    @Environment(\.dismiss) var dismiss
    
    @State private var selectedVehicleId: UUID?
    @State private var issueType: MaintenanceType = .repair
    @State private var severity: IssueSeverity = .medium
    @State private var title = ""
    @State private var description = ""
    @State private var affectsSafety = false
    @State private var showNoVehicleAlert = false
    
    enum IssueSeverity: String, CaseIterable {
        case low = "Low"
        case medium = "Medium"
        case high = "High"
        case critical = "Critical"
        
        var color: Color {
            switch self {
            case .low: return .green
            case .medium: return .orange
            case .high: return .red
            case .critical: return .purple
            }
        }
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section("Vehicle Information") {
                    if vehicleViewModel.vehicles.isEmpty {
                        HStack {
                            ProgressView()
                            Text("Loading assigned vehicle...")
                                .foregroundStyle(.secondary)
                        }
                    } else if vehicleViewModel.vehicles.count == 1 {
                        // Show assigned vehicle (non-editable)
                        let vehicle = vehicleViewModel.vehicles[0]
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Assigned Vehicle")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("\(vehicle.vehicleNumber) - \(vehicle.make) \(vehicle.model)")
                                .font(.body)
                        }
                    } else {
                        // No vehicle assigned - should not reach here
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.orange)
                                Text("No Vehicle Assigned")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                            }
                            Text("You do not have a vehicle assigned. Please contact your administrator to get a vehicle assigned before reporting issues.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }
                
                Section("Issue Details") {
                    Picker("Issue Type", selection: $issueType) {
                        ForEach([MaintenanceType.repair, MaintenanceType.inspection, MaintenanceType.emergency], id: \.self) { type in
                            Text(type.displayName).tag(type)
                        }
                    }
                    .accessibilityLabel("Issue Type")
                    .accessibilityHint("Select the type of issue")
                    
                    Picker("Severity", selection: $severity) {
                        ForEach(IssueSeverity.allCases, id: \.self) { level in
                            HStack {
                                Circle()
                                    .fill(level.color)
                                    .frame(width: 10, height: 10)
                                    .accessibilityHidden(true)
                                Text(level.rawValue)
                            }
                            .tag(level)
                        }
                    }
                    .accessibilityLabel("Severity")
                    .accessibilityHint("Select the severity level of the issue")
                    .accessibilityValue(severity.rawValue)
                    
                    TextField("Issue Title *", text: $title)
                        .font(.body)
                        .textInputAutocapitalization(.words)
                        .accessibilityLabel("Issue Title")
                        .accessibilityHint("Required field. Enter a brief title for the issue")
                    
                    Toggle("Affects Vehicle Safety", isOn: $affectsSafety)
                        .accessibilityLabel("Affects Vehicle Safety")
                        .accessibilityHint("Toggle if this issue affects vehicle safety")
                        .accessibilityValue(affectsSafety ? "On" : "Off")
                }
                
                Section("Description") {
                    TextEditor(text: $description)
                        .font(.body)
                        .frame(minHeight: 120)
                        .accessibilityLabel("Description")
                        .accessibilityHint("Required field. Describe the issue in detail")
                    
                    Text("Describe the issue in detail. Include when it started, how it affects the vehicle, and any unusual sounds or behaviors.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                
                Section {
                    Button {
                        Task {
                            let success = await submitIssue()
                            if success {
                                dismiss()
                            }
                        }
                    } label: {
                        HStack {
                            Spacer()
                            if maintenanceViewModel.isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle())
                            } else {
                                Text("Submit Issue Report")
                                    .font(.body)
                                    .fontWeight(.semibold)
                            }
                            Spacer()
                        }
                    }
                    .disabled(maintenanceViewModel.isLoading || !isFormValid)
                    .accessibilityLabel(maintenanceViewModel.isLoading ? "Submitting issue report, please wait" : "Submit Issue Report")
                    .accessibilityHint(isFormValid ? "Double tap to submit the issue report" : "Complete all required fields to enable submission")
                }
                
                if affectsSafety {
                    Section {
                        HStack(spacing: 12) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                            Text("This vehicle should not be used until the issue is resolved.")
                                .font(.caption)
                                .foregroundStyle(.red)
                        }
                    }
                }
            }
            .navigationTitle("Report Vehicle Issue")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .accessibilityLabel("Cancel")
                    .accessibilityHint("Double tap to cancel reporting issue")
                }
            }
            .task {
                await loadData()
            }
            .alert("Error", isPresented: $maintenanceViewModel.showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(maintenanceViewModel.errorMessage ?? "An error occurred")
            }
            .alert("No Vehicle Assigned", isPresented: $showNoVehicleAlert) {
                Button("OK", role: .cancel) {
                    dismiss()
                }
            } message: {
                Text("You do not have a vehicle assigned. Please contact your administrator to get a vehicle assigned before you can report issues.")
            }
        }
    }
    
    private var isFormValid: Bool {
        // Only allow submission if there's exactly one vehicle (the assigned one)
        vehicleViewModel.vehicles.count == 1 &&
        selectedVehicleId != nil &&
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private func loadData() async {
        // Try to get the driver's assigned vehicle
        if let assignedVehicle = await vehicleViewModel.getDriverVehicle() {
            selectedVehicleId = assignedVehicle.id
            // Load only the assigned vehicle to show
            vehicleViewModel.vehicles = [assignedVehicle]
        } else {
            // No assigned vehicle - set empty array to trigger the no-vehicle message
            vehicleViewModel.vehicles = []
            selectedVehicleId = nil
            // Show alert after a brief delay to ensure view is loaded
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                showNoVehicleAlert = true
            }
        }
    }
    
    private func submitIssue() async -> Bool {
        guard let vehicleId = selectedVehicleId else { return false }
        
        // Set maintenance details
        maintenanceViewModel.selectedVehicleId = vehicleId
        maintenanceViewModel.maintenanceType = issueType
        maintenanceViewModel.title = title
        maintenanceViewModel.description = buildDescription()
        maintenanceViewModel.scheduledDate = Date()
        maintenanceViewModel.notes = "Reported by driver. Severity: \(severity.rawValue)"
        
        let success = await maintenanceViewModel.scheduleMaintenance(affectsSafety: affectsSafety)
        
        // No need for separate update logic here as it's handled in VM now
        
        return success
    }
    
    private func buildDescription() -> String {
        var fullDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if affectsSafety {
            fullDescription += "\n\n⚠️ SAFETY ISSUE: This vehicle should not be operated until repairs are completed."
        }
        
        fullDescription += "\n\nSeverity Level: \(severity.rawValue)"
        
        return fullDescription
    }
}

#Preview {
    ReportIssueView()
}
