//
//  AdminMaintenanceDetailView.swift
//  Fleet Management
//
//  Created by Driksha Thakur on 16/01/26.
//

import SwiftUI
import Supabase

struct AdminMaintenanceDetailView: View {
    let record: MaintenanceRecord
    
    @StateObject private var maintenanceViewModel = MaintenanceViewModel.shared
    @StateObject private var vehicleViewModel = VehicleViewModel.shared
    @StateObject private var userViewModel = AdminViewModel.shared
    @State private var showingEditView = false
    @State private var vehicleInfo: Vehicle?
    @State private var maintainerName: String?
    @State private var partsUsed: [MaintenancePartUsage] = []
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Maintenance Header
                    HStack(alignment: .top, spacing: 16) {
                        // Maintenance Icon on Left
                        Image(systemName: "wrench.and.screwdriver.fill")
                            .font(.system(size: 50))
                            .foregroundColor(statusColor(for: record.status))
                            .frame(width: 90, height: 90)
                            .background(statusColor(for: record.status).opacity(0.1))
                            .clipShape(Circle())
                            .accessibilityHidden(true)
                        
                        // Details on Right
                        VStack(alignment: .leading, spacing: 8) {
                            Text(record.title)
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(.primary)
                            
                            Text(record.maintenanceType.displayName)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            // Status Badge
                            Text(record.status.displayName)
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(statusColor(for: record.status))
                                .cornerRadius(8)
                                .accessibilityLabel("Maintenance status: \(record.status.displayName)")
                        }
                        
                        Spacer()
                    }
                    .padding()
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(12)
                    
                    // Vehicle Information
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Vehicle")
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                        
                        if let vehicle = vehicleInfo {
                            DetailRow(label: "Vehicle Number", value: vehicle.vehicleNumber, icon: "car.fill")
                            DetailRow(label: "Make & Model", value: "\(vehicle.make) \(vehicle.model)", icon: "info.circle.fill")
                            DetailRow(label: "License Plate", value: vehicle.licensePlate, icon: "number")
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(12)
                    
                    // Maintenance Personal Information
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Maintenance Personal")
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                        
                        if let maintainer = maintainerName {
                            DetailRow(label: "Assigned To", value: maintainer, icon: "person.fill")
                        } else {
                            HStack {
                                Image(systemName: "person.fill.xmark")
                                    .foregroundColor(.orange)
                                    .accessibilityHidden(true)
                                Text("No maintenance personal assigned")
                                    .foregroundColor(.orange)
                            }
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(UIColor.tertiarySystemBackground))
                            .cornerRadius(8)
                            .accessibilityLabel("No maintenance personal assigned")
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(12)
                    
                    // Schedule & Cost
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Schedule & Cost")
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                        
                        DetailRow(label: "Scheduled Date", value: formatDate(record.scheduledDate), icon: "calendar")
                        
                        if let completedDate = record.completedDate {
                            DetailRow(label: "Completed Date", value: formatDate(completedDate), icon: "checkmark.circle.fill")
                        }
                        
                        if let cost = record.cost {
                            DetailRow(label: "Cost", value: "$\(cost)", icon: "dollarsign.circle.fill")
                        }
                        
                        if let mileage = record.mileageAtMaintenance {
                            DetailRow(label: "Mileage", value: "\(mileage) km", icon: "gauge.fill")
                        }
                        
                        if let nextDate = record.nextMaintenanceDate {
                            DetailRow(label: "Next Maintenance", value: formatDate(nextDate), icon: "calendar.badge.clock")
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(UIColor.secondarySystemBackground))
                    .cornerRadius(12)
                    
                    // Parts Used
                    if !partsUsed.isEmpty {
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Parts Used")
                                .font(.headline)
                                .fontWeight(.bold)
                                .foregroundColor(.primary)
                            
                            ForEach(partsUsed) { part in
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Part ID: \(part.partId.uuidString.prefix(8))...")
                                            .font(.subheadline)
                                            .foregroundColor(.primary)
                                        Text("Quantity: \(part.quantityUsed)")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    
                                    Spacer()
                                    
                                    Text("$\(part.totalCost)")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.primary)
                                }
                                .padding()
                                .background(Color(UIColor.tertiarySystemBackground))
                                .cornerRadius(8)
                            }
                            
                            HStack {
                                Text("Total Parts Cost")
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                
                                Spacer()
                                
                                Text("$\(partsUsed.reduce(Decimal(0)) { $0 + $1.totalCost })")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .foregroundColor(.green)
                            }
                            .padding()
                            .background(Color(UIColor.tertiarySystemBackground))
                            .cornerRadius(8)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(UIColor.secondarySystemBackground))
                        .cornerRadius(12)
                    }
                    
                    // Description & Notes
                    if let description = record.description, !description.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Description", systemImage: "doc.text.fill")
                                .font(.headline)
                                .foregroundColor(.primary)
                            
                            Text(description)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .padding()
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color(UIColor.tertiarySystemBackground))
                                .cornerRadius(8)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(UIColor.secondarySystemBackground))
                        .cornerRadius(12)
                    }
                    
                    if let notes = record.notes, !notes.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Notes", systemImage: "note.text")
                                .font(.headline)
                                .foregroundColor(.primary)
                            
                            Text(notes)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .padding()
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color(UIColor.tertiarySystemBackground))
                                .cornerRadius(8)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(UIColor.secondarySystemBackground))
                        .cornerRadius(12)
                    }
                }
                .padding()
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle("Maintenance Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                    .foregroundColor(.purple)
                    .accessibilityLabel("Close")
                    .accessibilityHint("Double tap to close maintenance details")
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingEditView = true
                    } label: {
                        Image(systemName: "pencil")
                            .foregroundColor(.purple)
                    }
                    .accessibilityLabel("Edit Maintenance")
                    .accessibilityHint("Double tap to edit maintenance record")
                }
            }
            .sheet(isPresented: $showingEditView) {
                EditMaintenanceView(record: record)
                    .onDisappear {
                        Task {
                            await maintenanceViewModel.fetchMaintenanceRecords()
                        }
                    }
            }
            .task {
                await fetchData()
            }
        }
    }
    
    private func fetchData() async {
        await fetchVehicleInfo()
        await fetchMaintainerName()
        await fetchPartsUsed()
    }
    
    private func fetchVehicleInfo() async {
        let supabase = AuthViewModel.shared.supabase
        do {
            let vehicles: [Vehicle] = try await supabase
                .from("vehicles")
                .select()
                .eq("id", value: record.vehicleId.uuidString)
                .execute()
                .value
            
            vehicleInfo = vehicles.first
        } catch {
            print("Error fetching vehicle info: \(error)")
        }
    }
    
    private func fetchMaintainerName() async {
        guard let maintainerId = record.maintainerId else {
            maintainerName = nil
            return
        }
        
        // Ensure users are fetched
        if userViewModel.users.isEmpty {
            await userViewModel.fetchUsers()
        }
        
        // Find the user in AdminViewModel's users array
        if let user = userViewModel.users.first(where: { $0.id == maintainerId }) {
            // Prefer full_name, fallback to email, then "No Email"
            if let fullName = user.full_name, !fullName.isEmpty {
                maintainerName = fullName
            } else if let email = user.email, !email.isEmpty {
                maintainerName = email
            } else {
                maintainerName = "No Email"
            }
        } else {
            maintainerName = "Unknown"
        }
    }
    
    private func fetchPartsUsed() async {
        await maintenanceViewModel.fetchPartsUsedForMaintenance(record.id)
        partsUsed = maintenanceViewModel.maintenancePartsUsage[record.id] ?? []
    }
    
    private func statusColor(for status: MaintenanceStatus) -> Color {
        switch status {
        case .scheduled: return .orange
        case .inProgress: return .blue
        case .completed: return .green
        case .overdue: return .red
        case .deferred: return .purple
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Helper Components
private struct DetailRow: View {
    let label: String
    let value: String
    let icon: String
    
    var body: some View {
        HStack {
            Label(label, systemImage: icon)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .frame(width: 150, alignment: .leading)
            
            Spacer()
            
            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(.primary)
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label): \(value)")
    }
}

#Preview {
    AdminMaintenanceDetailView(record: MaintenanceRecord(
        id: UUID(),
        vehicleId: UUID(),
        maintainerId: UUID(),
        maintenanceType: .routine,
        status: .scheduled,
        title: "Oil Change",
        description: "Regular oil change and filter replacement",
        scheduledDate: Date(),
        completedDate: nil,
        cost: 150.00,
        mileageAtMaintenance: 15000,
        nextMaintenanceDate: Date().addingTimeInterval(60*60*24*90),
        notes: "Use synthetic oil",
        reportedBy: nil,
        reporterRole: nil,
        createdAt: Date(),
        updatedAt: Date()
    ))
}
